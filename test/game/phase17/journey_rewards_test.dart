import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/boosters/booster_inventory.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/journey_rewards.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/game/progression/journey_state.dart';
import 'package:snap_circuit/game/progression/player_journey.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/progression/rewards_state.dart';

void main() {
  const track = JourneyRewards.standard;
  const config = EconomyConfig.standard;

  PlayerState player(int completed, {JourneyState? journey}) => PlayerState(
    progress: ProgressState(
      unlockedLevel: completed + 1,
      bestStars: {
        for (var l = 1; l <= completed; l++) CampaignStructure.levelId(l): 3,
      },
    ),
    wallet: Wallet(balance: 0),
    lives: const LivesState.full(5),
    rewards: RewardsState(journey: journey),
  );

  PlayerState updated(PlayerOutcome o) => (o as PlayerUpdated).state;

  group('track', () {
    test('a node every ten levels, with escalating tiers', () {
      expect(track.at(5), isNull);
      expect(track.at(15), isNull);
      expect(track.at(10)!.tier, JourneyTier.checkpoint);
      expect(track.at(50)!.tier, JourneyTier.booster);
      expect(track.at(100)!.tier, JourneyTier.sector);
      expect(track.at(500)!.tier, JourneyTier.world);
      expect(track.at(10000)!.tier, JourneyTier.world);
      expect(track.at(250)!.device, DeviceModel.chargingStation);
      expect(track.at(260)!.device, isNull);
    });

    test('totals stay a small share of the long-term economy', () {
      var coins = 0;
      var boosters = 0;
      for (var l = 10; l <= 10000; l += 10) {
        final node = track.at(l)!;
        coins += node.coins;
        boosters += node.contents.whereType<DailyBooster>().length;
      }
      expect(coins, 16800);
      expect(boosters, 220);
    });

    test('next major node finds sectors, worlds and devices', () {
      expect(track.nextMajor(12, last: 10000)!.level, 100);
      expect(track.nextMajor(200, last: 10000)!.level, 250);
      expect(track.nextMajor(9990, last: 10000)!.level, 10000);
      expect(track.nextMajor(10000, last: 10000), isNull);
    });
  });

  group('claims', () {
    test('a reached node pays once, then is claimed', () {
      final start = player(10);
      expect(start.journeyNode(10, track), JourneyNodeState.claimable);
      final claimed = updated(start.claimJourney(10, track, config, nowMs: 1));
      expect(claimed.wallet.balance, 10);
      expect(claimed.journeyNode(10, track), JourneyNodeState.claimed);
      expect(
        (claimed.claimJourney(
          10,
          track,
          config,
          nowMs: 2,
        ) as PlayerRejected).reason,
        PlayerRejection.journeyClaimed,
      );
    });

    test('unreached and non-node levels are locked', () {
      final p = player(9);
      for (final l in [10, 7, 20]) {
        expect(
          (p.claimJourney(l, track, config, nowMs: 1) as PlayerRejected).reason,
          PlayerRejection.journeyLocked,
        );
      }
    });

    test('booster nodes fill the inventory, or pay coins when it is full', () {
      final p = updated(player(50).claimJourney(50, track, config, nowMs: 1));
      expect(p.inventory.count(BoosterType.undo), 1);
      expect(p.wallet.balance, 10);
      final full = player(50).copyWith(
        inventory: BoosterInventory.empty.add(
          BoosterType.undo,
          BoosterInventory.maxPerType,
        ),
      );
      final paid = updated(full.claimJourney(50, track, config, nowMs: 1));
      expect(paid.wallet.balance, 10 + config.boosterCost(BoosterType.undo));
    });

    test('legacy nodes from before the upgrade never pay', () {
      final p = player(130, journey: JourneyState(baseline: 120, through: 120));
      expect(p.journeyNode(100, track), JourneyNodeState.legacy);
      expect(p.claimableJourney(track), [130]);
      expect(
        (p.claimJourney(100, track, config, nowMs: 1) as PlayerRejected).reason,
        PlayerRejection.journeyClaimed,
      );
    });

    test('out-of-order claims compact into the settled prefix', () {
      var p = player(40);
      p = updated(p.claimJourney(30, track, config, nowMs: 1));
      expect(p.rewards.journey.through, 0);
      expect(p.rewards.journey.claimed, {30});
      p = updated(p.claimJourney(10, track, config, nowMs: 1));
      p = updated(p.claimJourney(20, track, config, nowMs: 1));
      expect(p.rewards.journey.through, 30);
      expect(p.rewards.journey.claimed, isEmpty);
      expect(p.claimableJourney(track), [40]);
      expect(p.wallet.balance, 30);
    });

    test('claim all pays what one-by-one claims pay, in one state', () {
      final start = player(40);
      var oneByOne = start;
      for (final l in start.claimableJourney(track)) {
        oneByOne = updated(oneByOne.claimJourney(l, track, config, nowMs: 1));
      }
      final all = updated(
        start.claimJourneyAll(
          start.claimableJourney(track),
          track,
          config,
          nowMs: 1,
        ),
      );
      expect(all.wallet.balance, oneByOne.wallet.balance);
      expect(all.inventory, oneByOne.inventory);
      expect(all.rewards.journey.through, oneByOne.rewards.journey.through);
      expect(all.claimableJourney(track), isEmpty);
      // Replaying the same claim pays nothing more.
      expect(
        (all.claimJourneyAll(
          [10, 20],
          track,
          config,
          nowMs: 1,
        ) as PlayerRejected).reason,
        PlayerRejection.journeyClaimed,
      );
    });

    test('the owner validation case: 26 rewards, 1500 to 1860 coins', () {
      // Phase 18C §7: levels 1–260 done, 1,500 coins, nothing claimed.
      final p = player(260);
      final start = PlayerState(
        progress: p.progress,
        wallet: Wallet(balance: 1500),
        lives: p.lives,
        rewards: p.rewards,
      );
      final levels = start.claimableJourney(track);
      expect(levels, hasLength(26));
      final after = updated(
        start.claimJourneyAll(levels, track, config, nowMs: 1),
      );
      expect(after.wallet.balance, 1860);
      expect(after.inventory.count(BoosterType.hammer), 1);
      expect(after.inventory.count(BoosterType.hint), 2);
      expect(after.inventory.count(BoosterType.undo), 1);
      expect(after.inventory.count(BoosterType.freeTurn), 1);
      expect(after.inventory.count(BoosterType.shuffle), 0);
      expect(after.claimableJourney(track), isEmpty);
    });

    test('claim all skips nodes that are not claimable', () {
      final p = updated(
        player(20).claimJourneyAll([10, 20, 30], track, config, nowMs: 1),
      );
      expect(p.rewards.journey.through, 20);
      expect(p.wallet.balance, 20);
    });
  });

  group('json', () {
    test('round trips and rejects inconsistent data', () {
      final s = JourneyState(baseline: 10, through: 20, claimed: {40});
      expect(JourneyState.fromJson(s.toJson()), s);
      expect(
        () => JourneyState.fromJson({
          'baseline': 10,
          'through': 20,
          'claimed': [20],
        }),
        throwsFormatException,
      );
      expect(
        () => JourneyState.fromJson({
          'baseline': 30,
          'through': 20,
          'claimed': [],
        }),
        throwsFormatException,
      );
      expect(
        () => JourneyState.fromJson({'baseline': 0}),
        throwsFormatException,
      );
    });
  });
}
