import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/boosters/booster_inventory.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/daily/daily_challenge.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/game/progression/player_daily.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/solver/solver.dart';

void main() {
  const config = EconomyConfig.standard;
  const now = 1000;
  final day = LocalDay.of(2026, 12, 14); // a Monday

  PlayerState player({int coins = 200, BoosterInventory? inventory}) =>
      PlayerState(
        progress: ProgressState(unlockedLevel: 20, bestStars: const {}),
        wallet: Wallet(balance: coins),
        lives: const LivesState.full(5),
        inventory: inventory,
      );

  PlayerState updated(PlayerOutcome o) => (o as PlayerUpdated).state;

  group('local days', () {
    test('day numbers follow the calendar', () {
      expect(LocalDay.of(1970, 1, 1), 0);
      expect(LocalDay.of(2026, 12, 15) - LocalDay.of(2026, 12, 14), 1);
      expect(LocalDay.of(2027, 1, 1) - LocalDay.of(2026, 12, 31), 1);
      expect(LocalDay.iso(day), '2026-12-14');
      expect(LocalDay.weekday(day), 0, reason: 'Monday');
      expect(LocalDay.weekday(LocalDay.of(2026, 12, 20)), 6, reason: 'Sunday');
    });
  });

  group('daily rewards', () {
    test('the cycle is the GDD one', () {
      expect(config.dailyRewards, const [
        DailyCoins(30),
        DailyCoins(40),
        DailyBooster(BoosterType.hint),
        DailyCoins(60),
        DailyBooster(BoosterType.freeTurn),
        DailyBooster(BoosterType.hammer),
        DailyCoins(100),
      ]);
    });

    test('one claim per day, paid exactly once', () {
      var p = player();
      expect(p.dailyStatus(config, day).canClaim, isTrue);
      p = updated(p.claimDaily(config, day, nowMs: now));
      expect(p.wallet.balance, 230);
      expect(p.daily.claims, 1);
      expect(p.daily.lastClaimDay, day);
      expect(p.profile.stats.coinsEarned, 30);
      expect(p.dailyStatus(config, day).canClaim, isFalse);
      expect(
        (p.claimDaily(config, day, nowMs: now) as PlayerRejected).reason,
        PlayerRejection.dailyClaimed,
      );
      expect(p.dailyStatus(config, day + 1).reward, const DailyCoins(40));
    });

    test('a missed day never resets the cycle', () {
      var p = player();
      p = updated(p.claimDaily(config, day, nowMs: now));
      p = updated(p.claimDaily(config, day + 1, nowMs: now));
      // Five days away: the next claim is still the third step.
      final back = p.dailyStatus(config, day + 6);
      expect(back.step, 2);
      expect(back.reward, const DailyBooster(BoosterType.hint));
      p = updated(p.claimDaily(config, day + 6, nowMs: now));
      expect(p.inventory.count(BoosterType.hint), 1);
    });

    test('a full cycle pays every step, then starts again', () {
      var p = player();
      for (var i = 0; i < 7; i++) {
        p = updated(p.claimDaily(config, day + i, nowMs: now));
      }
      // 30+40+60+100 coins, the Full Voltage bonus, three boosters.
      expect(p.wallet.balance, 200 + 230 + config.voltageBonusCoins);
      expect(p.inventory.count(BoosterType.hint), 1);
      expect(p.inventory.count(BoosterType.freeTurn), 1);
      expect(p.inventory.count(BoosterType.hammer), 1);
      expect(p.dailyStatus(config, day + 7).step, 0);
    });

    test('a booster that would overflow the bag is paid in coins', () {
      final full = BoosterInventory.empty.add(
        BoosterType.hint,
        BoosterInventory.maxPerType,
      );
      var p = player(inventory: full);
      p = updated(p.claimDaily(config, day, nowMs: now));
      p = updated(p.claimDaily(config, day + 1, nowMs: now));
      p = updated(p.claimDaily(config, day + 2, nowMs: now));
      expect(p.inventory.count(BoosterType.hint), BoosterInventory.maxPerType);
      expect(
        p.wallet.balance,
        200 + 30 + 40 + config.boosterCost(BoosterType.hint),
      );
    });

    test('a clock moved back cannot claim again', () {
      var p = player();
      p = updated(p.claimDaily(config, day, nowMs: now));
      expect(p.dailyStatus(config, day - 3).canClaim, isFalse);
      expect(p.claimDaily(config, day - 3, nowMs: now), isA<PlayerRejected>());
    });
  });

  group('Voltage Streak', () {
    test('counts active days in the window and forgives absence', () {
      var p = player();
      for (var i = 0; i < 4; i++) {
        p = updated(p.claimDaily(config, day + i, nowMs: now));
      }
      expect(p.dailyStatus(config, day + 3).voltage, 4);
      // Two days away: the oldest days fall out, the rest stay lit.
      expect(p.dailyStatus(config, day + 8).voltage, 2);
      // A week away: dark, but the reward cycle kept its place.
      final later = p.dailyStatus(config, day + 20);
      expect(later.voltage, 0);
      expect(later.step, 4);
      p = updated(p.claimDaily(config, day + 20, nowMs: now));
      expect(p.dailyStatus(config, day + 20).voltage, 1);
    });

    test('Full Voltage pays once per window', () {
      var p = player();
      for (var i = 0; i < 7; i++) {
        p = updated(p.claimDaily(config, day + i, nowMs: now));
      }
      expect(p.daily.voltageBonusDay, day + 6);
      final balance = p.wallet.balance;
      p = updated(p.claimDaily(config, day + 7, nowMs: now));
      expect(p.wallet.balance, balance + 30, reason: 'no second bonus yet');
      for (var i = 8; i < 14; i++) {
        p = updated(p.claimDaily(config, day + i, nowMs: now));
      }
      expect(p.daily.voltageBonusDay, day + 13);
    });

    test('future days from a moved clock do not light bolts', () {
      const s = DailyState(activeDays: [10, 11, 12]);
      expect(s.voltage(11, 7), 2);
      expect(s.activeWith(13, 7), [10, 11, 12, 13]);
      expect(s.activeWith(20, 7), [20], reason: 'old days fall out');
    });
  });

  group('daily challenge reward', () {
    test('60 coins on the first win of the day, never twice', () {
      var p = player();
      expect(p.dailyStatus(config, day).challengeOpen, isTrue);
      p = updated(p.winChallenge(config, day, nowMs: now));
      expect(p.wallet.balance, 260);
      expect(p.daily.challengeWins, 1);
      expect(p.dailyStatus(config, day).challengeOpen, isFalse);
      expect(p.dailyStatus(config, day).voltage, 1, reason: 'counts as active');
      expect(
        (p.winChallenge(config, day, nowMs: now) as PlayerRejected).reason,
        PlayerRejection.challengeDone,
      );
      p = updated(p.winChallenge(config, day + 1, nowMs: now));
      expect(p.wallet.balance, 320);
    });
  });

  group('daily state json', () {
    test('round-trips and rejects bad documents', () {
      const s = DailyState(
        claims: 9,
        lastClaimDay: 20000,
        activeDays: [19995, 20000],
        voltageBonusDay: 19990,
        challengeDay: 20000,
        challengeWins: 3,
      );
      expect(DailyState.fromJson(s.toJson()), s);
      expect(s.hashCode, DailyState.fromJson(s.toJson()).hashCode);
      expect(DailyState.fromJson(DailyState.empty.toJson()), DailyState.empty);
      Map<String, Object?> with_(String k, Object? v) => {...s.toJson(), k: v};
      for (final bad in [
        with_('claims', -1),
        with_('lastClaimDay', 'today'),
        with_('activeDays', [3, 2]),
        with_('activeDays', ['x']),
        {...s.toJson()}..remove('challengeWins'),
        {...s.toJson(), 'extra': 1},
      ]) {
        expect(() => DailyState.fromJson(bad), throwsFormatException);
      }
    });
  });

  group('daily challenge puzzle', () {
    final campaign = Campaign.parse(
      File('assets/levels/campaign_v1.json').readAsStringSync(),
    );

    test('one deterministic, solver-verified puzzle per date', () {
      for (var d = day; d < day + 7; d++) {
        final a = DailyChallenge.build(d, campaign);
        final b = DailyChallenge.build(d, campaign);
        expect(a.level.puzzle.board, b.level.puzzle.board, reason: 'day $d');
        expect(a.level.id, 'daily-${LocalDay.iso(d)}');
        final solved = a.level.puzzle.withBoard(a.level.solution.board);
        expect(
          CircuitAnalyzer.analyze(solved).isSolved,
          isTrue,
          reason: 'the stored solution powers every receiver',
        );
        expect(a.level.moveBudget, greaterThanOrEqualTo(a.level.solution.cost));
        expect(
          CircuitSolver.solve(
            a.level.puzzle,
            limits: DailyChallenge.limits,
          ).status,
          isNot(SolveStatus.unsolvable),
        );
      }
      expect(
        DailyChallenge.build(day, campaign).level.puzzle.board,
        isNot(DailyChallenge.build(day + 1, campaign).level.puzzle.board),
      );
    });

    test('generation normally succeeds; the fallback is a campaign level', () {
      var generated = 0;
      for (var d = day; d < day + 14; d++) {
        if (DailyChallenge.build(d, campaign).source == DailySource.generated) {
          generated++;
        }
      }
      expect(generated, greaterThanOrEqualTo(12));
      final f = DailyChallenge.fallback(day, campaign);
      expect(f.source, DailySource.fallback);
      expect(f.level.id, DailyChallenge.idFor(day));
      expect(
        campaign.levels.any((l) => l.puzzle.board == f.level.puzzle.board),
        isTrue,
      );
    });

    test('seeds differ by day and attempt', () {
      final seeds = {
        for (var d = 0; d < 50; d++)
          for (var a = 0; a < DailyChallenge.attempts; a++)
            DailyChallenge.seedFor(day + d, a),
      };
      expect(seeds.length, 50 * DailyChallenge.attempts);
    });
  });
}
