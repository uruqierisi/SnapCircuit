import 'package:snap_circuit/game/ads/ad_state.dart';
import 'package:snap_circuit/game/boosters/booster_inventory.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/events/events_state.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/game/progression/player_daily.dart';
import 'package:snap_circuit/game/progression/player_profile.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/purchases/purchase_ledger.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/game/state/session_phase.dart';

/// Why a player-level command was refused. Nothing changes on refusal.
enum PlayerRejection {
  /// The level does not exist or is still locked.
  levelLocked,

  /// No life available to start a level.
  noLives,

  /// Another attempt is still active: resume or leave it, or settle it
  /// when it has finished.
  attemptInProgress,

  /// The session does not belong to the active attempt.
  staleAttempt,

  /// There is no finished attempt to settle.
  nothingToSettle,

  /// The event is not running (or its grace period is over), or the
  /// milestone is not reached yet.
  eventUnavailable,

  /// This Energy Crate was already opened.
  crateOpened,

  /// This rewarded-ad reward was already paid (duplicate callback).
  adRewardUsed,

  /// Today's rewarded ads are used up, or the placement does not apply.
  adUnavailable,

  /// The booster is not unlocked on this level, or disabled by it.
  boosterLocked,

  /// No free use, owned booster or enough coins to pay for it.
  boosterUnaffordable,

  /// A store pack would take the inventory past its cap.
  inventoryFull,

  /// Lives are already full: a refill would buy nothing.
  livesFull,

  /// The badge device has not been collected yet.
  badgeLocked,

  /// The purchase's transaction was delivered before (Phase 12).
  purchaseDelivered,

  /// The purchase lacks acceptable verification; nothing is granted.
  purchaseUnverified,

  /// The store reported a product this version does not offer.
  purchaseUnknown,

  /// A restore found no owned product that is not already applied.
  nothingToRestore,

  /// Today's daily reward is already claimed (or the clock moved back
  /// before the last claim).
  dailyClaimed,

  /// Today's daily challenge reward was already paid.
  challengeDone,

  /// The booster has nothing useful to do now (nothing is charged).
  boosterNotApplicable,

  /// The tile tap was refused (locked, fixed, no moves, wrong phase).
  moveRefused,
}

/// What [PlayerState.settle] did, for UI and analytics.
sealed class Settlement {
  const Settlement();
}

final class SettledWin extends Settlement {
  const SettledWin({
    required this.stars,
    required this.previousBest,
    required this.coins,
  });
  final int stars;
  final int previousBest;
  final int coins;
}

final class SettledFailure extends Settlement {
  const SettledFailure();
}

final class SettledAbandon extends Settlement {
  const SettledAbandon();
}

sealed class PlayerOutcome {
  const PlayerOutcome();
}

final class PlayerUpdated extends PlayerOutcome {
  const PlayerUpdated(this.state, [this.settlement]);
  final PlayerState state;
  final Settlement? settlement;
}

final class PlayerRejected extends PlayerOutcome {
  const PlayerRejected(this.reason);
  final PlayerRejection reason;
}

/// Everything persisted about the player: progress, coins, lives and the
/// active attempt. Saved as one document, so an attempt's result, its
/// reward and its life cost always land together (GDD §8, §11, TDD §7).
final class PlayerState {
  PlayerState({
    required this.progress,
    required this.wallet,
    required this.lives,
    this.active,
    BoosterInventory? inventory,
    this.profile = PlayerProfile.empty,
    this.daily = DailyState.empty,
    this.events = EventsState.empty,
    this.ads = AdState.empty,
    Set<String> celebrated = const {},
    PurchaseLedger? purchases,
  }) : celebrated = Set.unmodifiable(celebrated),
       purchases = purchases ?? PurchaseLedger.empty,
       inventory = inventory ?? BoosterInventory.empty;

  /// A new player at [nowMs]: starting coins, full lives, level 1.
  factory PlayerState.initial(EconomyConfig config, {required int nowMs}) {
    final start = Wallet(balance: 0).apply(
      CoinTransaction(
        id: 'start',
        amount: config.startingCoins,
        reason: CoinReason.starting,
        atMs: nowMs,
      ),
    );
    return PlayerState(
      progress: ProgressState.initial(),
      wallet: (start as WalletApplied).wallet,
      lives: LivesState.full(config.maxLives),
    );
  }

  final ProgressState progress;
  final Wallet wallet;
  final LivesState lives;

  /// Owned boosters (used before coins, GDD §12).
  final BoosterInventory inventory;

  /// Badge and lifetime counters (Phase 8, D-059).
  final PlayerProfile profile;

  /// Daily rewards, Voltage Streak and daily challenge (Phase 9, D-061).
  final DailyState daily;

  /// Power events and Energy Crates (Phase 10, D-063).
  final EventsState events;

  /// Watch & Earn and interstitial pacing (Phase 11, D-064).
  final AdState ads;

  /// Keys of milestones whose celebration was presented (Phase 11.5,
  /// D-065); never shown again.
  final Set<String> celebrated;

  /// Delivered real-money transactions and owned products (Phase 12).
  final PurchaseLedger purchases;

  /// The attempt in progress (or finished but not yet settled), if any.
  final GameSession? active;

  /// Lives credited up to [nowMs].
  PlayerState refreshLives(EconomyConfig config, {required int nowMs}) =>
      copyWith(
        lives: lives.refresh(
          nowMs: nowMs,
          max: config.maxLives,
          regen: config.lifeRegen,
        ),
      );

  /// Starts a fresh attempt at level [levelNumber] (also used for retry).
  /// Starting costs nothing but needs a life (GDD §8).
  PlayerOutcome startLevel(
    Campaign campaign,
    int levelNumber,
    EconomyConfig config, {
    required int nowMs,
  }) {
    final level = campaign.byNumber(levelNumber);
    if (level == null || !progress.isUnlocked(levelNumber)) {
      return const PlayerRejected(PlayerRejection.levelLocked);
    }
    // A running attempt must be resumed or left, a finished one settled.
    if (active != null) {
      return const PlayerRejected(PlayerRejection.attemptInProgress);
    }
    final refreshed = refreshLives(config, nowMs: nowMs);
    if (refreshed.lives.count <= 0) {
      return const PlayerRejected(PlayerRejection.noLives);
    }
    final (progressed, attemptId) = progress.nextAttempt();
    final session = GameSession.start(
      levelId: level.id,
      attemptId: attemptId,
      puzzle: level.puzzle,
      moveBudget: level.moveBudget,
      stars: level.stars,
    );
    return PlayerUpdated(
      refreshed.copyWith(progress: progressed, active: session),
    );
  }

  /// Stores a newer state of the active attempt.
  PlayerOutcome updateSession(GameSession session) {
    final current = active;
    if (current == null || current.attemptId != session.attemptId) {
      return const PlayerRejected(PlayerRejection.staleAttempt);
    }
    return PlayerUpdated(copyWith(active: session));
  }

  /// Applies a finished attempt exactly once: a win records stars and pays
  /// the reward, a failure costs one life, an abandon costs nothing. The
  /// attempt is cleared in the same state, so settling twice is impossible.
  PlayerOutcome settle(
    Campaign campaign,
    EconomyConfig config, {
    required int nowMs,
  }) {
    final session = active;
    if (session == null || !session.phase.isTerminal) {
      return const PlayerRejected(PlayerRejection.nothingToSettle);
    }
    final cleared = PlayerState(
      progress: progress,
      wallet: wallet,
      lives: lives,
      inventory: inventory,
      profile: profile,
      daily: daily,
      events: events,
      ads: ads,
      celebrated: celebrated,
      purchases: purchases,
    );
    final challengeDay = DailyIds.dayOf(session.levelId);
    switch (session.phase) {
      case Won(:final stars) when challengeDay != null:
        return _settleChallengeWin(config, challengeDay, stars, nowMs, cleared);
      case Won(:final stars):
        return _settleWin(campaign, config, session, stars, nowMs, cleared);
      case Failed() when challengeDay != null:
        // The daily challenge is a free bonus: losing it costs no life.
        return PlayerUpdated(
          cleared.copyWith(profile: profile.withStats(profile.stats.failed())),
          const SettledFailure(),
        );
      case Failed():
        final spent = lives
            .refresh(
              nowMs: nowMs,
              max: config.maxLives,
              regen: config.lifeRegen,
            )
            .spend(nowMs: nowMs, max: config.maxLives);
        return PlayerUpdated(
          cleared.copyWith(
            lives: spent ?? lives,
            profile: profile.withStats(profile.stats.failed()),
          ),
          const SettledFailure(),
        );
      case Abandoned():
        return PlayerUpdated(cleared, const SettledAbandon());
      case Playing() || Paused() || OutOfMoves():
        return const PlayerRejected(PlayerRejection.nothingToSettle);
    }
  }

  PlayerOutcome _settleWin(
    Campaign campaign,
    EconomyConfig config,
    GameSession session,
    int stars,
    int nowMs,
    PlayerState cleared,
  ) {
    final level = campaign.byId(session.levelId);
    if (level == null) {
      return const PlayerRejected(PlayerRejection.staleAttempt);
    }
    final previousBest = progress.starsFor(level.id);
    final coins = config.winReward(stars: stars, previousBest: previousBest);
    var nextWallet = wallet;
    if (coins > 0) {
      final outcome = wallet.apply(
        CoinTransaction(
          id: 'win:${session.attemptId}',
          amount: coins,
          reason: CoinReason.levelReward,
          atMs: nowMs,
        ),
      );
      if (outcome is WalletApplied) nextWallet = outcome.wallet;
    }
    return PlayerUpdated(
      cleared.copyWith(
        wallet: nextWallet,
        profile: profile.withStats(
          profile.stats.won(nextWallet == wallet ? 0 : coins),
        ),
        progress: progress.recordWin(
          levelId: level.id,
          levelNumber: level.number,
          stars: stars,
          lastLevel: campaign.levels.length,
        ),
      ),
      SettledWin(stars: stars, previousBest: previousBest, coins: coins),
    );
  }

  /// A daily challenge win: its reward once per day (Phase 9, D-061), no
  /// campaign stars or progress.
  PlayerOutcome _settleChallengeWin(
    EconomyConfig config,
    int day,
    int stars,
    int nowMs,
    PlayerState cleared,
  ) {
    final paid = cleared.winChallenge(config, day, nowMs: nowMs);
    final next = paid is PlayerUpdated ? paid.state : cleared;
    final coins = next.wallet.balance - cleared.wallet.balance;
    return PlayerUpdated(
      next.copyWith(profile: next.profile.withStats(next.profile.stats.won(0))),
      SettledWin(stars: stars, previousBest: 0, coins: coins),
    );
  }

  /// A copy with the given parts replaced. The active attempt can only be
  /// replaced here, never cleared (settling clears it).
  PlayerState copyWith({
    ProgressState? progress,
    Wallet? wallet,
    LivesState? lives,
    GameSession? active,
    BoosterInventory? inventory,
    PlayerProfile? profile,
    DailyState? daily,
    EventsState? events,
    AdState? ads,
    Set<String>? celebrated,
    PurchaseLedger? purchases,
  }) => PlayerState(
    progress: progress ?? this.progress,
    wallet: wallet ?? this.wallet,
    lives: lives ?? this.lives,
    active: active ?? this.active,
    inventory: inventory ?? this.inventory,
    profile: profile ?? this.profile,
    daily: daily ?? this.daily,
    events: events ?? this.events,
    ads: ads ?? this.ads,
    celebrated: celebrated ?? this.celebrated,
    purchases: purchases ?? this.purchases,
  );
}
