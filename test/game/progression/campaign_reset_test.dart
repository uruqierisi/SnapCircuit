import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/journey_rewards.dart';
import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/progression/campaign_reset.dart';
import 'package:snap_circuit/game/progression/player_celebrations.dart';
import 'package:snap_circuit/game/progression/player_journey.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';

import 'player_fixtures.dart';
import 'reset_fixtures.dart';

void main() {
  const config = EconomyConfig.standard;

  PlayerState updated(PlayerOutcome o) => switch (o) {
    PlayerUpdated(:final state) => state,
    PlayerRejected(:final reason) => throw StateError('$reason'),
  };

  /// Plays campaign level [n] to a win and settles it.
  (PlayerState, SettledWin) win(PlayerState p, int n) {
    final campaign = longCampaign();
    var next = updated(p.startLevel(campaign, n, config, nowMs: 1797800500000));
    final level = campaign.byNumber(n)!;
    next = updated(next.updateSession(playWitness(next.active!, level)));
    final settled = next.settle(campaign, config, nowMs: 1797800600000);
    return switch (settled) {
      PlayerUpdated(:final state, settlement: final SettledWin s) => (state, s),
      _ => throw StateError('not a win: $settled'),
    };
  }

  group('CampaignReset.apply', () {
    test('restarts the campaign at level 1', () {
      final before = ownerPlayer();
      expect(before.progress.unlockedLevel, 347);
      final after = CampaignReset.apply(before);
      expect(after.progress.unlockedLevel, 1);
      expect(after.progress.bestStars, isEmpty);
      expect(after.progress.totalStars, 0);
      expect(CampaignReset.isAtStart(after), isTrue);
      expect(CampaignReset.isAtStart(before), isFalse);
    });

    test('keeps coins, boosters, lives, timers and every other part', () {
      final before = ownerPlayer();
      final after = CampaignReset.apply(before);
      expect(CampaignReset.violations(before, after), isEmpty);
      final a = SaveCodec.encode(before);
      final b = SaveCodec.encode(after);
      for (final part in CampaignReset.preservedParts) {
        expect(b[part], a[part], reason: part);
      }
      expect(after.wallet.balance, 12345);
      expect(after.inventory.toJson(), {
        'hammer': 4,
        'hint': 7,
        'undo': 2,
        'shuffle': 5,
        'freeTurn': 3,
      });
      expect(after.lives.count, 3);
      expect(after.lives.regenAnchorMs, 1797800000000);
      expect(after.progress.attemptCounter, 912);
    });

    test('violations name any preserved part that changed', () {
      final before = ownerPlayer();
      final after = CampaignReset.apply(before);
      final robbed = after.copyWith(
        lives: after.lives.spend(nowMs: 1797800000000, max: config.maxLives),
        progress: ProgressState(unlockedLevel: 1, attemptCounter: 1),
      );
      expect(
        CampaignReset.violations(before, robbed),
        containsAll(['lives', 'progress.attemptCounter']),
      );
    });

    test('remembers every star already paid for', () {
      final before = ownerPlayer();
      final after = CampaignReset.apply(before);
      for (final MapEntry(:key, :value) in before.progress.bestStars.entries) {
        expect(after.progress.rewardBaseline(key), value, reason: key);
      }
      // A second reset keeps the best of both runs.
      final twice = CampaignReset.apply(after);
      expect(twice.progress.rewardedStars, after.progress.rewardedStars);
    });

    test('drops a campaign attempt in progress at no cost', () {
      final before = ownerPlayer();
      expect(before.active?.levelId, 'c003');
      final after = CampaignReset.apply(before);
      expect(after.active, isNull);
      expect(after.lives.count, before.lives.count);
    });

    test('replays campaign celebrations, keeps event ones presented', () {
      final after = CampaignReset.apply(ownerPlayer());
      expect(after.celebrated, {'event:reactor-20437'});
      // Nothing is pending at level 1, so no celebration fires at once.
      expect(
        after.pendingCelebrations(longCampaign(), EventConfig.standard),
        isEmpty,
      );
    });
  });

  group('after a reset', () {
    test('level 1 is playable and level 2 is locked', () {
      final after = CampaignReset.apply(ownerPlayer());
      final campaign = longCampaign();
      expect(
        after.startLevel(campaign, 1, config, nowMs: 1797800500000),
        isA<PlayerUpdated>(),
      );
      expect(
        after.startLevel(campaign, 2, config, nowMs: 1797800500000),
        isA<PlayerRejected>().having(
          (r) => r.reason,
          'reason',
          PlayerRejection.levelLocked,
        ),
      );
    });

    test('a replay pays no first-clear reward twice', () {
      final before = ownerPlayer(
        unlockedLevel: 3,
        bestStars: {'c001': 3, 'c002': 1},
      );
      var p = CampaignReset.apply(before);
      final coins = p.wallet.balance;

      final (afterOne, one) = win(p, 1);
      expect(one.coins, 0, reason: 'level 1 was paid 3 stars before');
      expect(one.previousBest, 0, reason: 'the new run shows no best yet');
      expect(one.rewardedBefore, 3);
      expect(afterOne.wallet.balance, coins);
      expect(afterOne.progress.unlockedLevel, 2);

      final (afterTwo, two) = win(afterOne, 2);
      expect(
        two.coins,
        (two.stars - 1) * config.replayCoinsPerExtraStar,
        reason: 'only stars above the old best pay, as on any replay',
      );
      expect(afterTwo.wallet.balance, coins + two.coins);

      final (_, three) = win(afterTwo, 3);
      expect(
        three.coins,
        config.firstWinCoins[three.stars - 1],
        reason: 'a level never cleared before pays its first-clear reward',
      );
      p = afterTwo;
      expect(p.progress.unlockedLevel, 3);
    });

    test('claimed Journey Rewards stay claimed', () {
      const track = JourneyRewards.standard;
      final after = CampaignReset.apply(ownerPlayer());
      // Replayed through level 320 (claimed before the reset).
      final replayed = after.copyWith(
        progress: ProgressState(
          unlockedLevel: 321,
          bestStars: {for (final id in levelIds(1, 320)) id: 2},
          attemptCounter: after.progress.attemptCounter,
          rewardedStars: after.progress.rewardedStars,
        ),
      );
      for (final level in [10, 300, 320]) {
        expect(
          replayed.journeyNode(level, track),
          JourneyNodeState.claimed,
          reason: '$level',
        );
        expect(
          replayed.claimJourney(level, track, config, nowMs: 1),
          isA<PlayerRejected>(),
        );
      }
      expect(replayed.journeyNode(310, track), JourneyNodeState.claimable);
    });

    test('the reset save reads back identically', () {
      final after = CampaignReset.apply(ownerPlayer());
      final text = SaveCodec.encodeText(after);
      final again = SaveCodec.decodeText(text, longCampaign());
      expect(again.discardedAttempt, isFalse);
      expect(SaveCodec.encodeText(again.state), text);
    });
  });
}
