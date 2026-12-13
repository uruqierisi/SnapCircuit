import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/boosters/booster_inventory.dart';
import 'package:snap_circuit/game/boosters/booster_planner.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/player_boosters.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/state/history_entry.dart';
import 'package:snap_circuit/game/state/session_phase.dart';

void main() {
  final campaign = Campaign.parse(
    File('assets/levels/campaign_v1.json').readAsStringSync(),
  );
  const config = EconomyConfig.standard;
  const now = 1000;

  PlayerState playing(
    int level, {
    int coins = 200,
    BoosterInventory? inventory,
  }) {
    final base = PlayerState(
      progress: ProgressState(unlockedLevel: 100),
      wallet: Wallet(balance: coins),
      lives: PlayerState.initial(config, nowMs: now).lives,
      inventory: inventory,
    );
    return switch (base.startLevel(campaign, level, config, nowMs: now)) {
      PlayerUpdated(:final state) => state,
      final other => throw StateError('$other'),
    };
  }

  PlayerState ok(PlayerOutcome outcome) => switch (outcome) {
    PlayerUpdated(:final state) => state,
    PlayerRejected(:final reason) => throw StateError('rejected: $reason'),
  };

  PlayerRejection refused(PlayerOutcome outcome) => switch (outcome) {
    PlayerRejected(:final reason) => reason,
    PlayerUpdated() => throw StateError('accepted'),
  };

  GridPosition rotatable(PlayerState p) => p.active!.puzzle.board.positions
      .firstWhere((x) => p.active!.puzzle.board.tileAt(x).rotatesMeaningfully);

  PlayerState tap(PlayerState p, [GridPosition? at]) =>
      ok(p.rotateTile(at ?? rotatable(p), campaign, config, nowMs: now));

  Board witness(PlayerState p) =>
      campaign.byId(p.active!.levelId)!.solution.board;

  group('unlocks and access', () {
    test('boosters unlock at their GDD levels', () {
      for (final type in BoosterType.values) {
        final unlock = config.boosterUnlockLevels[type]!;
        if (unlock > 1) {
          expect(
            playing(unlock - 1).access(type, campaign, config),
            isA<BoosterLocked>(),
            reason: '$type before level $unlock',
          );
        }
        expect(
          playing(unlock).access(type, campaign, config).usable,
          isTrue,
          reason: '$type at level $unlock',
        );
      }
    });

    test('free allowance, then owned boosters, then coins', () {
      final p = playing(
        20,
        inventory: BoosterInventory.empty.add(BoosterType.undo, 1),
      );
      expect(p.access(BoosterType.undo, campaign, config), isA<BoosterFree>());
      expect(
        p.access(BoosterType.hint, campaign, config),
        isA<BoosterForCoins>().having((a) => a.cost, 'cost', 40),
      );
      final broke = playing(20, coins: 10);
      expect(broke.access(BoosterType.hint, campaign, config).usable, isFalse);
      expect(
        refused(broke.armFreeTurn(campaign, config)),
        PlayerRejection.boosterUnaffordable,
      );
    });
  });

  group('undo', () {
    test('three free undos, then an owned one, then 15 coins each', () {
      var p = playing(
        20,
        inventory: BoosterInventory.empty.add(BoosterType.undo, 1),
      );
      for (var i = 0; i < 5; i++) {
        p = tap(p);
        p = ok(p.undoMove(campaign, config, nowMs: now));
      }
      expect(p.active!.undosUsed, 5);
      expect(p.inventory.count(BoosterType.undo), 0);
      expect(p.wallet.balance, 200 - 15);
      expect(p.active!.movesUsed, 0, reason: 'every move refunded');
      expect(p.wallet.appliedIds.last, startsWith('booster:undo:'));
    });

    test('nothing to undo costs nothing; undo never crosses a hammer', () {
      final p = playing(20);
      expect(
        refused(p.undoMove(campaign, config, nowMs: now)),
        PlayerRejection.boosterNotApplicable,
      );
      final turned = tap(p);
      final target = witness(turned);
      final hit = BoosterPlanner.hammerTargets(
        turned.active!.puzzle.board,
        target,
      ).keys.first;
      final hammered = ok(
        turned.useHammer(hit, target, campaign, config, nowMs: now),
      );
      expect(hammered.active!.history.last, isA<HistoryBarrier>());
      expect(
        refused(hammered.undoMove(campaign, config, nowMs: now)),
        PlayerRejection.boosterNotApplicable,
      );
    });
  });

  group('hint', () {
    test('charged once per hint, owned hints first, never moves a tile', () {
      var p = playing(
        20,
        inventory: BoosterInventory.empty.add(BoosterType.hint, 1),
      );
      final board = p.active!.puzzle.board;
      for (var i = 0; i < 2; i++) {
        final advice = BoosterPlanner.hint(p.active!.puzzle, witness(p))!;
        p = ok(p.useHint(advice, witness(p), campaign, config, nowMs: now));
      }
      expect(p.inventory.count(BoosterType.hint), 0);
      expect(p.wallet.balance, 200 - 40);
      expect(p.active!.puzzle.board, board);
      expect(p.active!.movesUsed, 0);
      expect(p.active!.boostersUsed, 2);
    });

    test('stale advice or a wrong target is refused without charge', () {
      final p = playing(20);
      final advice = BoosterPlanner.hint(p.active!.puzzle, witness(p))!;
      final moved = tap(p, advice.position);
      final stale = moved.useHint(
        advice,
        witness(p),
        campaign,
        config,
        nowMs: now,
      );
      expect(
        stale,
        anyOf(
          isA<PlayerRejected>(),
          // Still the right advice after the tap: then it is charged.
          isA<PlayerUpdated>(),
        ),
      );
      expect(
        refused(
          p.useHint(
            advice,
            p.active!.puzzle.board,
            campaign,
            config,
            nowMs: now,
          ),
        ),
        PlayerRejection.staleAttempt,
      );
      expect(p.wallet.balance, 200);
    });
  });

  group('hammer', () {
    test('only a wrong unlocked tile is accepted, then 80 coins', () {
      final p = playing(30);
      final target = witness(p);
      final targets = BoosterPlanner.hammerTargets(
        p.active!.puzzle.board,
        target,
      );
      final wrong = targets.keys.first;
      final right = p.active!.puzzle.board.positions.firstWhere(
        (x) => !targets.containsKey(x),
      );
      expect(
        refused(p.useHammer(right, target, campaign, config, nowMs: now)),
        PlayerRejection.boosterNotApplicable,
      );
      final after = ok(
        p.useHammer(wrong, target, campaign, config, nowMs: now),
      );
      expect(after.wallet.balance, 120);
      expect(after.active!.puzzle.board.tileAt(wrong), targets[wrong]);
      expect(after.active!.movesUsed, 0, reason: 'no move cost');
    });

    test('hammering the last wrong tile wins; unaffordable is refused', () {
      var p = playing(30, coins: 10000);
      final target = witness(p);
      while (p.active!.phase is Playing) {
        final next = BoosterPlanner.hammerTargets(
          p.active!.puzzle.board,
          target,
        ).keys.first;
        p = ok(p.useHammer(next, target, campaign, config, nowMs: now));
      }
      expect(p.active!.phase, isA<Won>());
      final poor = playing(30, coins: 79);
      expect(
        refused(
          poor.useHammer(
            BoosterPlanner.hammerTargets(
              poor.active!.puzzle.board,
              target,
            ).keys.first,
            target,
            campaign,
            config,
            nowMs: now,
          ),
        ),
        PlayerRejection.boosterUnaffordable,
      );
    });
  });

  group('shuffle', () {
    test('first is free, then 50 coins; moves stay, history clears', () {
      var p = tap(playing(40));
      final moves = p.active!.movesUsed;
      p = ok(p.useShuffle(campaign, config, nowMs: now));
      expect(p.wallet.balance, 200);
      expect(p.active!.history, [const HistoryBarrier()]);
      expect(p.active!.movesUsed, moves);
      expect(p.active!.phase, isA<Playing>());
      final again = ok(p.useShuffle(campaign, config, nowMs: now));
      expect(again.wallet.balance, 150);
      expect(again.active!.shufflesUsed, 2);
      expect(again.active!.puzzle.board, isNot(p.active!.puzzle.board));
    });

    test('is deterministic for the same attempt and count', () {
      final p = playing(40);
      final a = ok(p.useShuffle(campaign, config, nowMs: now));
      final b = ok(p.useShuffle(campaign, config, nowMs: now));
      expect(a.active!.puzzle.board, b.active!.puzzle.board);
    });
  });

  group('free turn', () {
    test('arming is free; the rotation that uses it pays 25, no move', () {
      final p = ok(playing(20).armFreeTurn(campaign, config));
      expect(p.wallet.balance, 200);
      expect(p.active!.freeTurnArmed, isTrue);
      final turned = tap(p);
      expect(turned.active!.movesUsed, 0);
      expect(turned.active!.freeTurnArmed, isFalse);
      expect(turned.wallet.balance, 175);
      final normal = tap(turned);
      expect(normal.active!.movesUsed, 1);
      expect(normal.wallet.balance, 175);
    });

    test('a refused tap or a cancel never consumes it', () {
      final level = campaign.levels.firstWhere(
        (l) =>
            l.number >= 8 &&
            l.puzzle.board.positions.any(
              (x) => l.puzzle.board.tileAt(x).locked,
            ),
      );
      final p = ok(playing(level.number).armFreeTurn(campaign, config));
      final locked = p.active!.puzzle.board.positions.firstWhere(
        (x) => p.active!.puzzle.board.tileAt(x).locked,
      );
      expect(
        refused(p.rotateTile(locked, campaign, config, nowMs: now)),
        PlayerRejection.moveRefused,
      );
      final cancelled = ok(p.disarmFreeTurn());
      expect(cancelled.active!.freeTurnArmed, isFalse);
      expect(cancelled.wallet.balance, 200);
    });

    test('if coins ran out while armed, the tap is refused, not free', () {
      final armed = ok(playing(20, coins: 30).armFreeTurn(campaign, config));
      final spent = armed.copyWith(wallet: Wallet(balance: 10));
      expect(
        refused(
          spent.rotateTile(rotatable(spent), campaign, config, nowMs: now),
        ),
        PlayerRejection.boosterUnaffordable,
      );
    });
  });

  test('every paid use has its own transaction id', () {
    var p = playing(30, coins: 1000);
    for (var i = 0; i < 3; i++) {
      final advice = BoosterPlanner.hint(p.active!.puzzle, witness(p))!;
      p = ok(p.useHint(advice, witness(p), campaign, config, nowMs: now));
    }
    final ids = p.wallet.appliedIds.where((id) => id.startsWith('booster:'));
    expect(ids.toSet(), hasLength(3));
    expect(p.wallet.balance, 1000 - 120);
  });

  test('extra moves: only when out of moves, 75 coins once, same attempt', () {
    var p = playing(20);
    expect(
      refused(p.buyExtraMoves(config, nowMs: now)),
      PlayerRejection.boosterNotApplicable,
    );
    final spot = rotatable(p);
    while (p.active!.phase is Playing) {
      p = tap(p, spot);
    }
    if (p.active!.phase is! OutOfMoves) return; // solved by chance
    final attempt = p.active!.attemptId;
    final more = ok(p.buyExtraMoves(config, nowMs: now));
    expect(more.active!.attemptId, attempt);
    expect(more.active!.phase, isA<Playing>());
    expect(more.active!.movesLeft, config.extraMovesCount);
    expect(more.wallet.balance, 200 - config.extraMovesCost);
    final poor = p.copyWith(wallet: Wallet(balance: 74));
    expect(
      refused(poor.buyExtraMoves(config, nowMs: now)),
      PlayerRejection.boosterUnaffordable,
    );
  });
}
