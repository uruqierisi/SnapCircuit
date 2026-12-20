import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/ads/ad_config.dart';
import 'package:snap_circuit/game/ads/ad_state.dart';
import 'package:snap_circuit/game/ads/power_charge.dart';
import 'package:snap_circuit/game/boosters/booster_inventory.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/progression/player_ads.dart';
import 'package:snap_circuit/game/progression/player_power_charge.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';

void main() {
  const ads = AdConfig.standard;
  const economy = EconomyConfig.standard;
  const now = 9000000;
  const today = 20440;

  PlayerState player({
    int coins = 100,
    AdState adState = AdState.empty,
    BoosterInventory? inventory,
  }) => PlayerState(
    progress: ProgressState(unlockedLevel: 20, bestStars: const {}),
    wallet: Wallet(balance: coins),
    lives: const LivesState.full(5),
    inventory: inventory,
    ads: adState,
  );

  PlayerState ok(PlayerOutcome o) => switch (o) {
    PlayerUpdated(:final state) => state,
    PlayerRejected(:final reason) => throw StateError('rejected: $reason'),
  };

  PlayerRejection refused(PlayerOutcome o) => switch (o) {
    PlayerRejected(:final reason) => reason,
    PlayerUpdated() => throw StateError('accepted'),
  };

  PlayerOutcome claim(PlayerState p, String token, {int day = today}) =>
      p.claimPowerCharge(ads, economy, day, token, nowMs: now);

  group('config', () {
    test('owner brief rewards: 15, 25, then 40 and a Hint', () {
      const c = PowerChargeConfig.standard;
      expect(c.chambers, 3);
      expect(c.milestones[0], [const DailyCoins(15)]);
      expect(c.milestones[1], [const DailyCoins(25)]);
      expect(c.milestones[2], [
        const DailyCoins(40),
        const DailyBooster(BoosterType.hint),
      ]);
      expect(c.dailyCoins, 80);
      expect(c.autoAfterRounds, 3);
    });

    test('existing ad rules are unchanged', () {
      expect(ads.watchEarnRewards, [
        const DailyCoins(30),
        const DailyCoins(30),
        const DailyBooster(BoosterType.hint),
      ]);
      expect(ads.watchEarnDailyMax, 3);
    });
  });

  group('charging', () {
    test('three chambers pay in order, then nothing more today', () {
      var p = player();
      expect(p.powerChargeStatus(ads, today).charged, 0);
      p = ok(claim(p, 't1'));
      expect(p.wallet.balance, 115);
      expect(p.powerChargeStatus(ads, today).charged, 1);
      p = ok(claim(p, 't2'));
      expect(p.wallet.balance, 140);
      final hints = p.inventory.count(BoosterType.hint);
      p = ok(claim(p, 't3'));
      expect(p.wallet.balance, 180);
      expect(p.inventory.count(BoosterType.hint), hints + 1);
      final status = p.powerChargeStatus(ads, today);
      expect(status.complete, isTrue);
      expect(status.remaining, 0);
      expect(status.next, isNull);
      expect(refused(claim(p, 't4')), PlayerRejection.adUnavailable);
    });

    test('a duplicated completion callback pays once', () {
      final p = ok(claim(player(), 'same'));
      expect(refused(claim(p, 'same')), PlayerRejection.adRewardUsed);
      expect(p.wallet.balance, 115);
    });

    test('a full Hint slot pays its coin value instead', () {
      var p = player(
        inventory: BoosterInventory.empty.add(
          BoosterType.hint,
          BoosterInventory.maxPerType,
        ),
      );
      p = ok(claim(ok(claim(ok(claim(p, 'a')), 'b')), 'c'));
      expect(
        p.wallet.balance,
        100 + 80 + economy.boosterCost(BoosterType.hint),
      );
    });

    test('a new local day charges from empty again', () {
      var p = player();
      for (final t in ['a', 'b', 'c']) {
        p = ok(claim(p, t));
      }
      expect(p.powerChargeStatus(ads, today + 1).charged, 0);
      p = ok(claim(p, 'd', day: today + 1));
      expect(p.powerChargeStatus(ads, today + 1).charged, 1);
    });

    test('Watch & Earn and Power Charge share one daily allowance', () {
      var p = ok(p0WatchEarn(player(), economy, today, now));
      expect(p.powerChargeStatus(ads, today).charged, 1);
      p = ok(claim(p, 'x'));
      p = ok(claim(p, 'y'));
      expect(refused(claim(p, 'z')), PlayerRejection.adUnavailable);
    });

    test('disabled: nothing is paid', () {
      const off = AdConfig(powerCharge: PowerChargeConfig(enabled: false));
      final out = player().claimPowerCharge(
        off,
        economy,
        today,
        't',
        nowMs: now,
      );
      expect(refused(out), PlayerRejection.adUnavailable);
      expect(player().powerChargeOn(off), isFalse);
      expect(player().powerChargeOn(AdConfig.disabled), isFalse);
    });
  });

  group('automatic presentation', () {
    test('only after three wins, once a day, while chambers remain', () {
      final p = player();
      expect(p.powerChargeDue(ads, today, roundsWon: 2), isFalse);
      expect(p.powerChargeDue(ads, today, roundsWon: 3), isTrue);
      final shown = p.markPowerChargePresented(today);
      expect(shown.powerChargeDue(ads, today, roundsWon: 9), isFalse);
      expect(shown.powerChargeDue(ads, today + 1, roundsWon: 3), isTrue);
      var full = player();
      for (final t in ['a', 'b', 'c']) {
        full = ok(claim(full, t));
      }
      expect(full.powerChargeDue(ads, today, roundsWon: 5), isFalse);
    });
  });

  group('save', () {
    test('presentedDay round-trips and old saves load without it', () {
      const old = AdState(day: today, watched: 1, tokens: {'a': today});
      final json = old.toJson();
      expect(json.containsKey('presentedDay'), isFalse);
      expect(AdState.fromJson(json), old);
      final marked = old.copyWith(presentedDay: today);
      expect(AdState.fromJson(marked.toJson()), marked);
      expect(AdState.fromJson(marked.toJson()).presentedDay, today);
    });
  });
}

/// One Watch & Earn claim (the Phase 11 placement).
PlayerOutcome p0WatchEarn(
  PlayerState p,
  EconomyConfig economy,
  int today,
  int now,
) => p.claimWatchReward(AdConfig.standard, economy, today, 'we', nowMs: now);
