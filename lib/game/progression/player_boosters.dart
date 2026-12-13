import 'package:snap_circuit/game/boosters/booster_planner.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/game/state/session_phase.dart';

/// What using a booster would cost right now (GDD §12): a free allowance
/// first (Undo, Shuffle), then an owned booster, then coins.
sealed class BoosterAccess {
  const BoosterAccess();

  bool get usable => switch (this) {
    BoosterLocked() => false,
    BoosterFree() || BoosterOwned() => true,
    BoosterForCoins(:final affordable) => affordable,
  };
}

/// Not available on this level (unlock level or level rule).
final class BoosterLocked extends BoosterAccess {
  const BoosterLocked(this.unlockLevel);
  final int unlockLevel;
}

/// [remaining] free uses left in this attempt.
final class BoosterFree extends BoosterAccess {
  const BoosterFree(this.remaining);
  final int remaining;
}

/// [count] owned; one is used.
final class BoosterOwned extends BoosterAccess {
  const BoosterOwned(this.count);
  final int count;
}

/// Paid with [cost] coins.
final class BoosterForCoins extends BoosterAccess {
  const BoosterForCoins({required this.cost, required this.affordable});
  final int cost;
  final bool affordable;
}

/// Booster rules on the player (GDD §12). Every use is one state change:
/// the board effect and its payment land together, or nothing changes.
/// Nothing is charged for a refused, useless or stale request.
extension PlayerBoosters on PlayerState {
  /// How [type] can be used in the active attempt.
  BoosterAccess access(
    BoosterType type,
    Campaign campaign,
    EconomyConfig config,
  ) {
    final session = active;
    final level = session == null ? null : campaign.byId(session.levelId);
    final unlock = config.boosterUnlockLevels[type] ?? 1;
    if (session == null ||
        level == null ||
        // A daily challenge (number 0) offers what the campaign unlocked.
        !config.isBoosterUnlocked(
          type,
          level.number == 0 ? progress.unlockedLevel : level.number,
        ) ||
        level.disabledBoosters.contains(type)) {
      return BoosterLocked(unlock);
    }
    final free = switch (type) {
      BoosterType.undo => config.freeUndosPerAttempt - session.undosUsed,
      BoosterType.shuffle =>
        config.freeShufflesPerAttempt - session.shufflesUsed,
      _ => 0,
    };
    if (free > 0) return BoosterFree(free);
    if (inventory.has(type)) return BoosterOwned(inventory.count(type));
    final cost = config.boosterCost(type);
    return BoosterForCoins(cost: cost, affordable: wallet.balance >= cost);
  }

  /// A tile tap. With a Free Turn armed the rotation is free of moves and
  /// the Free Turn is paid now, by the rotation that consumes it.
  PlayerOutcome rotateTile(
    GridPosition position,
    Campaign campaign,
    EconomyConfig config, {
    required int nowMs,
  }) {
    final session = active;
    if (session == null) {
      return const PlayerRejected(PlayerRejection.staleAttempt);
    }
    final armed = session.freeTurnArmed;
    final result = session.rotate(position);
    if (result case SessionAccepted(session: final next)) {
      if (!armed) return updateSession(next);
      return _paid(
        BoosterType.freeTurn,
        campaign,
        config,
        session,
        next.countBoosterUse(),
        nowMs,
      );
    }
    return const PlayerRejected(PlayerRejection.moveRefused);
  }

  /// Undo the latest manual rotation (3 free per attempt, then paid).
  PlayerOutcome undoMove(
    Campaign campaign,
    EconomyConfig config, {
    required int nowMs,
  }) {
    final session = active;
    if (session == null || !session.canUndo) {
      return const PlayerRejected(PlayerRejection.boosterNotApplicable);
    }
    return switch (session.undo()) {
      SessionAccepted(session: final next) => _paid(
        BoosterType.undo,
        campaign,
        config,
        session,
        next,
        nowMs,
      ),
      SessionRejected() => const PlayerRejected(
        PlayerRejection.boosterNotApplicable,
      ),
    };
  }

  /// Arms Free Turn. Free to arm and to cancel: only the rotation that
  /// uses it pays ([rotateTile]).
  PlayerOutcome armFreeTurn(Campaign campaign, EconomyConfig config) {
    final session = active;
    final gate = _gate(BoosterType.freeTurn, campaign, config);
    if (gate != null) return gate;
    return switch (session?.armFreeTurn()) {
      SessionAccepted(session: final next) => updateSession(next),
      _ => const PlayerRejected(PlayerRejection.boosterNotApplicable),
    };
  }

  PlayerOutcome disarmFreeTurn() => switch (active?.disarmFreeTurn()) {
    SessionAccepted(session: final next) => updateSession(next),
    _ => const PlayerRejected(PlayerRejection.boosterNotApplicable),
  };

  /// Pays for [advice] after re-deriving it from the live board and
  /// [target] (which must solve the live board). The board is unchanged.
  PlayerOutcome useHint(
    HintAdvice advice,
    Board target,
    Campaign campaign,
    EconomyConfig config, {
    required int nowMs,
  }) {
    final session = active;
    final gate = _gate(BoosterType.hint, campaign, config);
    if (gate != null) return gate;
    if (session == null || session.phase is! Playing) {
      return const PlayerRejected(PlayerRejection.boosterNotApplicable);
    }
    if (!_solvesLive(session, target) ||
        BoosterPlanner.hint(session.puzzle, target) != advice) {
      return const PlayerRejected(PlayerRejection.staleAttempt);
    }
    return _paid(
      BoosterType.hint,
      campaign,
      config,
      session,
      session.countBoosterUse(),
      nowMs,
    );
  }

  /// Snaps the tile at [position] to its orientation in [target], which
  /// must solve the live board. Refused (free) for any other tile.
  PlayerOutcome useHammer(
    GridPosition position,
    Board target,
    Campaign campaign,
    EconomyConfig config, {
    required int nowMs,
  }) {
    final session = active;
    final gate = _gate(BoosterType.hammer, campaign, config);
    if (gate != null) return gate;
    if (session == null || !_solvesLive(session, target)) {
      return const PlayerRejected(PlayerRejection.staleAttempt);
    }
    final tile = BoosterPlanner.hammerTargets(
      session.puzzle.board,
      target,
    )[position];
    if (tile == null) {
      return const PlayerRejected(PlayerRejection.boosterNotApplicable);
    }
    return switch (session.hammer(position, tile)) {
      SessionAccepted(session: final next) => _paid(
        BoosterType.hammer,
        campaign,
        config,
        session,
        next,
        nowMs,
      ),
      SessionRejected() => const PlayerRejected(
        PlayerRejection.boosterNotApplicable,
      ),
    };
  }

  /// Re-orients the unlocked tiles into a verified, unsolved configuration
  /// solvable within the moves left (GDD §12). Deterministic per attempt
  /// and shuffle count. Free of charge when no candidate exists.
  PlayerOutcome useShuffle(
    Campaign campaign,
    EconomyConfig config, {
    required int nowMs,
  }) {
    final session = active;
    final gate = _gate(BoosterType.shuffle, campaign, config);
    if (gate != null) return gate;
    final level = session == null ? null : campaign.byId(session.levelId);
    if (session == null || level == null || session.phase is! Playing) {
      return const PlayerRejected(PlayerRejection.boosterNotApplicable);
    }
    final target = BoosterPlanner.targetFor(
      session.puzzle,
      witness: level.solution.board,
    );
    final plan = target == null
        ? null
        : BoosterPlanner.shuffle(
            session.puzzle,
            solution: target,
            movesLeft: session.movesLeft,
            seed: shuffleSeed(session),
          );
    if (plan == null) {
      return const PlayerRejected(PlayerRejection.boosterNotApplicable);
    }
    return switch (session.shuffle(plan.board)) {
      SessionAccepted(session: final next) => _paid(
        BoosterType.shuffle,
        campaign,
        config,
        session,
        next,
        nowMs,
      ),
      SessionRejected() => const PlayerRejected(
        PlayerRejection.boosterNotApplicable,
      ),
    };
  }

  /// Out of Moves recovery (GDD §8): [EconomyConfig.extraMovesCount] more
  /// moves for [EconomyConfig.extraMovesCost] coins, same attempt.
  PlayerOutcome buyExtraMoves(EconomyConfig config, {required int nowMs}) {
    final session = active;
    if (session == null) {
      return const PlayerRejected(PlayerRejection.boosterNotApplicable);
    }
    final granted = session.grantMoves(config.extraMovesCount);
    if (granted is! SessionAccepted) {
      return const PlayerRejected(PlayerRejection.boosterNotApplicable);
    }
    final paid = wallet.apply(
      CoinTransaction(
        id: 'moves:${session.attemptId}:${session.moveBudget}',
        amount: -config.extraMovesCost,
        reason: CoinReason.extraMoves,
        atMs: nowMs,
      ),
    );
    if (paid is! WalletApplied) {
      return const PlayerRejected(PlayerRejection.boosterUnaffordable);
    }
    return PlayerUpdated(
      copyWith(
        active: granted.session,
        wallet: paid.wallet,
        profile: profile.withStats(profile.stats.spent(config.extraMovesCost)),
      ),
    );
  }

  /// Stable 32-bit seed from the attempt id and shuffle count (FNV-1a).
  static int shuffleSeed(GameSession session) {
    var h = 0x811C9DC5;
    for (final unit
        in '${session.attemptId}#${session.shufflesUsed}'.codeUnits) {
      h = ((h ^ unit) * 0x01000193) & 0xFFFFFFFF;
    }
    return h;
  }

  PlayerOutcome? _gate(
    BoosterType type,
    Campaign campaign,
    EconomyConfig config,
  ) => switch (access(type, campaign, config)) {
    BoosterLocked() => const PlayerRejected(PlayerRejection.boosterLocked),
    final a when !a.usable => const PlayerRejected(
      PlayerRejection.boosterUnaffordable,
    ),
    _ => null,
  };

  /// Charges [type] as [access] says (judged on [before]) and stores
  /// [after], all in one state; refused when it cannot be paid.
  PlayerOutcome _paid(
    BoosterType type,
    Campaign campaign,
    EconomyConfig config,
    GameSession before,
    GameSession after,
    int nowMs,
  ) {
    var nextWallet = wallet;
    var nextInventory = inventory;
    var coins = 0;
    switch (access(type, campaign, config)) {
      case BoosterLocked():
        return const PlayerRejected(PlayerRejection.boosterLocked);
      case BoosterFree():
        break;
      case BoosterOwned():
        final taken = inventory.take(type);
        if (taken == null) {
          return const PlayerRejected(PlayerRejection.boosterUnaffordable);
        }
        nextInventory = taken;
      case BoosterForCoins(:final cost):
        final n = type == BoosterType.undo
            ? before.undosUsed
            : before.boostersUsed;
        final outcome = wallet.apply(
          CoinTransaction(
            id: 'booster:${type.code}:${before.attemptId}:$n',
            amount: -cost,
            reason: CoinReason.boosterPurchase,
            atMs: nowMs,
          ),
        );
        if (outcome is! WalletApplied) {
          return const PlayerRejected(PlayerRejection.boosterUnaffordable);
        }
        nextWallet = outcome.wallet;
        coins = cost;
    }
    return PlayerUpdated(
      copyWith(
        active: after,
        wallet: nextWallet,
        inventory: nextInventory,
        profile: profile.withStats(profile.stats.usedBooster(coins: coins)),
      ),
    );
  }

  bool _solvesLive(GameSession session, Board target) =>
      BoosterPlanner.targetFor(session.puzzle, witness: target) == target;
}
