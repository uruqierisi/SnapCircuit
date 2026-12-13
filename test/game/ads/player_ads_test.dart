import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/ads/ad_config.dart';
import 'package:snap_circuit/game/ads/ad_state.dart';
import 'package:snap_circuit/game/ads/interstitial_policy.dart';
import 'package:snap_circuit/game/boosters/booster_inventory.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/progression/player_ads.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/state/session_phase.dart';

import '../progression/player_fixtures.dart';

void main() {
  const ads = AdConfig.standard;
  const economy = EconomyConfig.standard;
  const now = 9000000;
  const today = 20440;

  PlayerState player({
    int coins = 100,
    LivesState lives = const LivesState.full(5),
    AdState adState = AdState.empty,
    BoosterInventory? inventory,
  }) => PlayerState(
    progress: ProgressState(unlockedLevel: 20, bestStars: const {}),
    wallet: Wallet(balance: coins),
    lives: lives,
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

  group('config', () {
    test('Watch & Earn never offers more than three a day', () {
      expect(ads.watchEarnDailyMax, 3);
      const generous = AdConfig(
        watchEarnRewards: [
          DailyCoins(1),
          DailyCoins(2),
          DailyCoins(3),
          DailyCoins(4),
        ],
      );
      expect(generous.watchEarnDailyMax, 3);
    });

    test('defaults follow GDD §16', () {
      expect(ads.interstitialFirstLevel, 11);
      expect(ads.interstitialEveryCompletions, 3);
      expect(ads.interstitialGapMs, 180000);
    });
  });

  group('Watch & Earn', () {
    test('pays each reward in order, three a day, then none', () {
      var p = player();
      p = ok(p.claimWatchReward(ads, economy, today, 't1', nowMs: now));
      expect(p.wallet.balance, 130);
      p = ok(p.claimWatchReward(ads, economy, today, 't2', nowMs: now));
      expect(p.wallet.balance, 160);
      p = ok(p.claimWatchReward(ads, economy, today, 't3', nowMs: now));
      expect(p.inventory.count(BoosterType.hint), 1);
      expect(p.watchEarnStatus(ads, today).next, isNull);
      expect(
        refused(p.claimWatchReward(ads, economy, today, 't4', nowMs: now)),
        PlayerRejection.adUnavailable,
      );
      // A new day starts again.
      final next = p.watchEarnStatus(ads, today + 1);
      expect(next.watched, 0);
      expect(next.next, const DailyCoins(30));
    });

    test('a duplicated completion callback pays once', () {
      final p = ok(
        player().claimWatchReward(ads, economy, today, 'dup', nowMs: now),
      );
      expect(
        refused(p.claimWatchReward(ads, economy, today, 'dup', nowMs: now)),
        PlayerRejection.adRewardUsed,
      );
      expect(p.wallet.balance, 130);
      expect(p.ads.watchedOn(today), 1);
    });

    test('nothing is offered when ads are disabled', () {
      expect(player().watchEarnStatus(AdConfig.disabled, today).next, isNull);
      expect(
        refused(
          player().claimWatchReward(
            AdConfig.disabled,
            economy,
            today,
            't',
            nowMs: now,
          ),
        ),
        PlayerRejection.adUnavailable,
      );
    });

    test('old reward tokens are forgotten after a day', () {
      const state = AdState(tokens: {'old': today - 3, 'new': today});
      final kept = state.tokensWith('fresh', today);
      expect(kept.keys, unorderedEquals(['new', 'fresh']));
    });
  });

  group('recovery', () {
    test('extra moves only when out of moves, once per token', () {
      final small = smallCampaign();
      final fresh = PlayerState.initial(economy, nowMs: now).copyWith(
        progress: ProgressState(unlockedLevel: 3, bestStars: const {}),
      );
      var p = ok(fresh.startLevel(small, 2, economy, nowMs: now));
      expect(
        refused(p.adExtraMoves(ads, economy, today, 'm', nowMs: now)),
        PlayerRejection.adUnavailable,
      );
      final out = waste(p.active!, p.active!.moveBudget);
      expect(out.phase, isA<OutOfMoves>());
      p = ok(p.updateSession(out));
      final before = p.wallet.balance;
      final more = ok(p.adExtraMoves(ads, economy, today, 'm', nowMs: now));
      expect(more.active!.moveBudget, out.moveBudget + economy.extraMovesCount);
      expect(more.active!.phase, isA<Playing>());
      expect(more.wallet.balance, before, reason: 'the ad replaces coins');
      expect(more.ads.lastRewardedMs, now);
      expect(
        refused(more.adExtraMoves(ads, economy, today, 'm', nowMs: now)),
        PlayerRejection.adRewardUsed,
      );
    });

    test('an extra life only when lives are not full', () {
      expect(
        refused(player().adExtraLife(ads, economy, today, 'l', nowMs: now)),
        PlayerRejection.adUnavailable,
      );
      final low = player(lives: const LivesState(count: 2, regenAnchorMs: now));
      final up = ok(low.adExtraLife(ads, economy, today, 'l', nowMs: now));
      expect(up.lives.count, 3);
      expect(
        refused(up.adExtraLife(ads, economy, today, 'l', nowMs: now)),
        PlayerRejection.adRewardUsed,
      );
    });

    test('recovery placements can be switched off', () {
      const off = AdConfig(rewardedExtraLife: false);
      final low = player(lives: const LivesState(count: 2, regenAnchorMs: now));
      expect(
        refused(low.adExtraLife(off, economy, today, 'l', nowMs: now)),
        PlayerRejection.adUnavailable,
      );
    });
  });

  group('interstitial policy', () {
    InterstitialVerdict decide({
      AdConfig config = ads,
      AdState state = const AdState(completions: 3),
      int at = now,
      int level = 20,
      int launched = 0,
      int shown = 0,
      bool lostLife = false,
    }) => InterstitialPolicy.decide(
      config,
      state,
      nowMs: at,
      completedLevel: level,
      launchedAtMs: launched,
      shownThisSession: shown,
      lostLifeJustNow: lostLife,
    );

    test('shows at a natural break when every rule allows it', () {
      expect(decide(), InterstitialVerdict.show);
    });

    test('each rule holds it back', () {
      expect(decide(config: AdConfig.disabled), InterstitialVerdict.disabled);
      expect(
        decide(config: const AdConfig(interstitialsEnabled: false)),
        InterstitialVerdict.disabled,
      );
      expect(decide(level: 10), InterstitialVerdict.earlyLevel);
      expect(decide(lostLife: true), InterstitialVerdict.afterLifeLoss);
      expect(decide(launched: now - 1000), InterstitialVerdict.afterLaunch);
      expect(
        decide(state: const AdState(completions: 2)),
        InterstitialVerdict.tooFewCompletions,
      );
      expect(
        decide(
          state: const AdState(completions: 5, lastInterstitialMs: now - 1000),
        ),
        InterstitialVerdict.cooldown,
      );
      expect(
        decide(
          state: const AdState(completions: 5, lastRewardedMs: now - 1000),
        ),
        InterstitialVerdict.afterRewarded,
      );
      expect(decide(shown: 4), InterstitialVerdict.sessionCap);
    });

    test('completions count up and reset when one is shown', () {
      var p = player();
      for (var i = 0; i < 3; i++) {
        p = p.countAdCompletion();
      }
      expect(p.ads.completions, 3);
      p = p.recordInterstitial(now);
      expect(p.ads.completions, 0);
      expect(p.ads.lastInterstitialMs, now);
    });
  });

  test('ad state round-trips through JSON', () {
    const state = AdState(
      day: today,
      watched: 2,
      tokens: {'a': today},
      lastRewardedMs: 5,
      lastInterstitialMs: 6,
      completions: 1,
    );
    expect(AdState.fromJson(state.toJson()), state);
    expect(AdState.fromJson(AdState.empty.toJson()), AdState.empty);
  });
}
