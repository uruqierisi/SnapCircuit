import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/boosters/booster_inventory.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/game/progression/player_boosters.dart';
import 'package:snap_circuit/game/progression/player_profile.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/player_store.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/state/session_phase.dart';

import 'player_fixtures.dart';

void main() {
  final campaign = Campaign.parse(
    File('assets/levels/campaign_v1.json').readAsStringSync(),
  );
  const config = EconomyConfig.standard;
  const now = 1000;
  final hint3 = config.storePacks.firstWhere((p) => p.id == 'hint3');

  PlayerState player({
    int unlocked = 20,
    int coins = 500,
    int lives = 5,
    BoosterInventory? inventory,
    Map<String, int> best = const {},
  }) => PlayerState(
    progress: ProgressState(unlockedLevel: unlocked, bestStars: best),
    wallet: Wallet(balance: coins),
    lives: LivesState(count: lives, regenAnchorMs: lives < 5 ? now : null),
    inventory: inventory,
  );

  PlayerState ok(PlayerOutcome outcome) => switch (outcome) {
    PlayerUpdated(:final state) => state,
    PlayerRejected(:final reason) => throw StateError('rejected: $reason'),
  };

  PlayerRejection refused(PlayerOutcome outcome) => switch (outcome) {
    PlayerRejected(:final reason) => reason,
    PlayerUpdated() => throw StateError('accepted'),
  };

  group('catalogue', () {
    test('every pack is a discount on buying each use in a level', () {
      expect(config.storePacks, isNotEmpty);
      expect({for (final p in config.storePacks) p.id}, hasLength(5));
      for (final p in config.storePacks) {
        final single = config.boosterCost(p.booster) * p.count;
        expect(p.price, lessThan(single), reason: p.id);
        expect(p.price, greaterThan(single * 0.8), reason: '${p.id} ≤ 20 %');
      }
      expect(
        {for (final p in config.storePacks) p.booster},
        BoosterType.values.toSet(),
        reason: 'one pack per booster',
      );
    });
  });

  group('booster packs', () {
    test('a pack moves coins, goods and counters together', () {
      final p = ok(player().buyPack(hint3, config, nowMs: now));
      expect(p.wallet.balance, 500 - hint3.price);
      expect(p.inventory.count(BoosterType.hint), 3);
      expect(p.profile.stats.purchases, 1);
      expect(p.profile.stats.coinsSpent, hint3.price);
      expect(p.wallet.hasApplied('store:hint3:0'), isTrue);
      final q = ok(p.buyPack(hint3, config, nowMs: now));
      expect(q.inventory.count(BoosterType.hint), 6);
      expect(q.wallet.hasApplied('store:hint3:1'), isTrue);
    });

    test('a locked booster cannot be bought before its unlock level', () {
      final hammer = config.storePacks.firstWhere(
        (p) => p.booster == BoosterType.hammer,
      );
      final early = player(unlocked: 11);
      expect(early.packAvailability(hammer, config), StoreAvailability.locked);
      expect(
        refused(early.buyPack(hammer, config, nowMs: now)),
        PlayerRejection.boosterLocked,
      );
      expect(
        player(unlocked: 12).packAvailability(hammer, config),
        StoreAvailability.available,
      );
    });

    test('unaffordable and full packs change nothing', () {
      final poor = player(coins: hint3.price - 1);
      expect(
        refused(poor.buyPack(hint3, config, nowMs: now)),
        PlayerRejection.boosterUnaffordable,
      );
      final full = player(inventory: BoosterInventory({BoosterType.hint: 98}));
      expect(full.packAvailability(hint3, config), StoreAvailability.full);
      expect(
        refused(full.buyPack(hint3, config, nowMs: now)),
        PlayerRejection.inventoryFull,
      );
    });

    test('bought boosters are used before coins in a level', () {
      final stocked = ok(player().buyPack(hint3, config, nowMs: now));
      final started = ok(stocked.startLevel(campaign, 20, config, nowMs: now));
      expect(
        started.access(BoosterType.hint, campaign, config),
        isA<BoosterOwned>(),
      );
    });
  });

  group('lives refill', () {
    test('refills to the maximum for its price', () {
      final p = ok(player(lives: 1).refillLives(config, nowMs: now));
      expect(p.lives.count, config.maxLives);
      expect(p.lives.regenAnchorMs, isNull);
      expect(p.wallet.balance, 500 - config.refillLivesCost);
      expect(p.profile.stats.purchases, 1);
    });

    test('is refused while full or unaffordable', () {
      expect(
        refused(player().refillLives(config, nowMs: now)),
        PlayerRejection.livesFull,
      );
      expect(
        refused(player(lives: 0, coins: 10).refillLives(config, nowMs: now)),
        PlayerRejection.boosterUnaffordable,
      );
    });

    test('regenerated lives are counted before judging "full"', () {
      final later = now + config.lifeRegen.inMilliseconds * 5;
      expect(
        refused(player(lives: 2).refillLives(config, nowMs: later)),
        PlayerRejection.livesFull,
      );
    });
  });

  group('profile badge', () {
    test('only a collected device can be the badge', () {
      expect(
        refused(player().setBadge(DeviceModel.lamp, campaign)),
        PlayerRejection.badgeLocked,
      );
      final l10 = campaign.byNumber(10)!.id;
      final p = ok(player(best: {l10: 1}).setBadge(DeviceModel.lamp, campaign));
      expect(p.profile.badge, DeviceModel.lamp);
      expect(ok(p.setBadge(null, campaign)).profile.badge, isNull);
    });
  });

  group('lifetime stats', () {
    test('wins, earnings, failures and booster use are counted', () {
      final small = smallCampaign();
      var p = PlayerState.initial(config, nowMs: now);
      p = ok(p.startLevel(small, 1, config, nowMs: now));
      p = ok(p.updateSession(playWitness(p.active!, small.levels.first)));
      p = ok(p.settle(small, config, nowMs: now));
      expect(p.profile.stats.wins, 1);
      expect(p.profile.stats.coinsEarned, greaterThan(0));
      expect(p.profile.stats.failures, 0);

      p = ok(p.startLevel(small, 2, config, nowMs: now));
      final out = waste(p.active!, p.active!.moveBudget);
      expect(out.phase, isA<OutOfMoves>());
      p = ok(p.updateSession(accepted(out.finalizeFailure())));
      p = ok(p.settle(small, config, nowMs: now));
      expect(p.profile.stats.failures, 1);
      expect(p.profile.stats.wins, 1);

      // A paid booster counts as a use and as coins spent.
      final busy = ok(
        player(coins: 500).startLevel(campaign, 20, config, nowMs: now),
      );
      final armed = ok(busy.armFreeTurn(campaign, config));
      final cell = armed.active!.puzzle.board.positions.firstWhere(
        (x) => armed.active!.puzzle.board.tileAt(x).rotatesMeaningfully,
      );
      final used = ok(armed.rotateTile(cell, campaign, config, nowMs: now));
      expect(used.profile.stats.boostersUsed, 1);
      expect(
        used.profile.stats.coinsSpent,
        config.boosterCost(BoosterType.freeTurn),
      );
    });

    test('stats survive equality and JSON', () {
      const s = PlayerStats(wins: 2, coinsSpent: 15, purchases: 1);
      expect(PlayerStats.fromJson(s.toJson()), s);
      expect(s.hashCode, PlayerStats.fromJson(s.toJson()).hashCode);
      expect(s.won(30).coinsEarned, 30);
      expect(s.failed().failures, 1);
      expect(s.earned(5).coinsEarned, 5);
      expect(s.usedBooster(coins: 40).coinsSpent, 55);
      expect(
        PlayerProfile.fromJson(
          const PlayerProfile(badge: DeviceModel.fan, stats: s).toJson(),
        ),
        const PlayerProfile(badge: DeviceModel.fan, stats: s),
      );
    });

    test('ranks follow total stars', () {
      expect(PlayerRank.forStars(0), PlayerRank.apprentice);
      expect(PlayerRank.forStars(30), PlayerRank.technician);
      expect(PlayerRank.forStars(299), PlayerRank.masterElectrician);
      expect(PlayerRank.forStars(300), PlayerRank.gridArchitect);
      expect(PlayerRank.gridArchitect.next, PlayerRank.powerDirector);
      expect(PlayerRank.forStars(24000), PlayerRank.circuitSovereign);
      expect(PlayerRank.circuitSovereign.next, isNull);
      // Every rank is reachable within the 10,000-level campaign.
      expect(PlayerRank.values.last.stars, lessThanOrEqualTo(30000));
      expect(PlayerRank.apprentice.next, PlayerRank.technician);
    });
  });
}
