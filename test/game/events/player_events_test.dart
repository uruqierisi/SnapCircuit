import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/boosters/booster_inventory.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/events/energy_crate.dart';
import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/events/event_definition.dart';
import 'package:snap_circuit/game/events/events_state.dart';
import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/game/progression/player_events.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';

void main() {
  const config = EventConfig.standard;
  const economy = EconomyConfig.standard;
  const now = 5000;
  const levels = 100;
  final monday = LocalDay.of(2026, 12, 14);

  PlayerState player({
    int unlocked = 20,
    Map<String, int> stars = const {},
    BoosterInventory? inventory,
    EventsState events = EventsState.empty,
  }) => PlayerState(
    progress: ProgressState(unlockedLevel: unlocked, bestStars: stars),
    wallet: Wallet(balance: 100),
    lives: const LivesState.full(5),
    inventory: inventory,
    events: events,
  );

  PlayerState updated(PlayerOutcome o) => (o as PlayerUpdated).state;

  EventGain win(int stars, {int coins = 20, bool fresh = false}) =>
      (stars: stars, coins: coins, newLevel: fresh);

  String reactorId(int day) =>
      config.scheduledOn(day).firstWhere((e) => e.template.key == 'reactor').id;

  group('schedule', () {
    test('the reactor runs Monday to Sunday', () {
      for (var d = monday; d < monday + 7; d++) {
        final reactor = config.scheduledOn(d).first;
        expect(reactor.template.key, 'reactor');
        expect(reactor.startDay, monday);
        expect(reactor.endDay, monday + 7);
      }
      expect(config.scheduledOn(monday + 7).first.startDay, monday + 7);
    });

    test('one challenge at a time, rotating every three days', () {
      final keys = <String>[];
      for (var d = monday; d < monday + 12; d += 3) {
        final challenge = config.scheduledOn(d)[1];
        expect(challenge.activeOn(d), isTrue);
        expect(challenge.template.durationDays, 3);
        keys.add(challenge.template.key);
      }
      expect(keys.toSet(), {'circuit', 'energy', 'perfect', 'sector'});
    });

    test('is deterministic and covers days before the anchor', () {
      for (final d in [0, 100, config.challengeAnchorDay - 1, monday]) {
        final a = config.scheduledOn(d);
        expect(config.scheduledOn(d), a);
        for (final e in a) {
          expect(e.activeOn(d), isTrue, reason: '${e.id} on $d');
        }
      }
    });

    test('ids round-trip and unknown ids are refused', () {
      for (final e in config.scheduledOn(monday)) {
        expect(config.byId(e.id), e);
      }
      expect(config.byId('mystery-20000'), isNull);
      expect(config.byId('reactor'), isNull);
      expect(config.byId('reactor-x'), isNull);
      expect(config.byId('reactor--3')?.startDay, -3);
      expect(config.byId('Reactor-3'), isNull);
    });

    test('milestones ascend and every crate has contents', () {
      for (final t in [config.reactor, ...config.challenges]) {
        for (var i = 1; i < t.milestones.length; i++) {
          expect(
            t.milestones[i].target,
            greaterThan(t.milestones[i - 1].target),
          );
        }
        expect(t.milestones.every((m) => m.crate.contents.isNotEmpty), isTrue);
      }
    });
  });

  group('eligibility', () {
    test('a brand-new player sees no events yet', () {
      expect(
        player(unlocked: 1).eventViews(config, monday, levels: levels),
        isEmpty,
      );
    });

    test('the sector milestone needs an uncleared level', () {
      final allClear = {
        for (var n = 1; n <= levels; n++) 'c${n.toString().padLeft(3, '0')}': 3,
      };
      var sectorDay = monday;
      while (config.scheduledOn(sectorDay)[1].template.key != 'sector') {
        sectorDay++;
      }
      final keys = player(unlocked: 100, stars: allClear)
          .eventViews(config, sectorDay, levels: levels)
          .map((v) => v.template.key);
      expect(keys, ['reactor']);
      expect(
        player()
            .eventViews(config, sectorDay, levels: levels)
            .map((v) => v.template.key),
        ['reactor', 'sector'],
      );
    });
  });

  group('progress', () {
    test('each metric counts only what it measures', () {
      final p = player().recordEventWin(
        config,
        monday,
        win(3, coins: 25, fresh: true),
        levels: levels,
      );
      final views = p.eventViews(config, monday, levels: levels);
      expect(views.first.value, 3, reason: 'reactor: stars');
      final challenge = views[1];
      final expected = switch (challenge.template.metric) {
        EventMetric.levelsWon => 1,
        EventMetric.coinsEarned => 25,
        EventMetric.perfectWins => 1,
        EventMetric.newLevels => 1,
        EventMetric.reactorCharge => 3,
      };
      expect(challenge.value, expected);
    });

    test('progress caps at the final milestone', () {
      var p = player();
      for (var i = 0; i < 40; i++) {
        p = p.recordEventWin(config, monday, win(3), levels: levels);
      }
      expect(p.events.of(reactorId(monday)).value, config.reactor.finalTarget);
    });

    test('ineligible players record nothing', () {
      final p = player(unlocked: 1)
          .recordEventWin(config, monday, win(3), levels: levels);
      expect(p.events, EventsState.empty);
    });
  });

  group('Energy Crates', () {
    PlayerState charged(int value) => player(
      events: EventsState({reactorId(monday): EventProgress(value: value)}),
    );

    test('a reached crate pays its fixed contents exactly once', () {
      final id = reactorId(monday);
      final p = charged(20);
      expect(p.eventViews(config, monday, levels: levels).first.claimable, [
        0,
        1,
      ]);
      final once = updated(
        p.openCrate(config, economy, id, 1, monday, nowMs: now),
      );
      expect(once.wallet.balance, 140, reason: '40 coins');
      expect(once.inventory.count(BoosterType.hint), 1);
      expect(once.events.of(id).claimed, {1});
      expect(
        once.openCrate(config, economy, id, 1, monday, nowMs: now),
        isA<PlayerRejected>().having(
          (r) => r.reason,
          'reason',
          PlayerRejection.crateOpened,
        ),
      );
    });

    test('unreached, unknown and out-of-range crates are refused', () {
      final id = reactorId(monday);
      final p = charged(7);
      for (final (eventId, index) in [
        (id, 0),
        (id, 9),
        (id, -1),
        ('nope-1', 0),
      ]) {
        expect(
          p.openCrate(config, economy, eventId, index, monday, nowMs: now),
          isA<PlayerRejected>().having(
            (r) => r.reason,
            'reason',
            PlayerRejection.eventUnavailable,
          ),
        );
      }
    });

    test('crates open during the grace period, not after it', () {
      final id = reactorId(monday);
      final p = charged(8);
      final ended = monday + 7;
      expect(
        p.eventViews(config, ended, levels: levels).map((v) => v.event.id),
        contains(id),
      );
      expect(
        p.openCrate(config, economy, id, 0, ended + 1, nowMs: now),
        isA<PlayerUpdated>(),
      );
      expect(
        p.openCrate(
          config,
          economy,
          id,
          0,
          ended + config.graceDays,
          nowMs: now,
        ),
        isA<PlayerRejected>(),
      );
    });

    test('a booster over the cap is paid as coins, never lost', () {
      final full = BoosterInventory.empty.add(
        BoosterType.hint,
        BoosterInventory.maxPerType,
      );
      final id = reactorId(monday);
      final p = charged(20).copyWith(inventory: full);
      final opened = updated(
        p.openCrate(config, economy, id, 1, monday, nowMs: now),
      );
      expect(
        opened.inventory.count(BoosterType.hint),
        BoosterInventory.maxPerType,
      );
      expect(
        opened.wallet.balance,
        100 + 40 + economy.boosterCost(BoosterType.hint),
      );
    });

    test('crate equality covers tier and contents', () {
      const a = EnergyCrate(CrateTier.spark, [DailyCoins(30)]);
      expect(a, const EnergyCrate(CrateTier.spark, [DailyCoins(30)]));
      expect(
        a == const EnergyCrate(CrateTier.charge, [DailyCoins(30)]),
        isFalse,
      );
      expect(a.coins, 30);
    });
  });

  group('safe expiration', () {
    test('unopened crates are delivered once after the grace period', () {
      final id = reactorId(monday);
      final p = player(
        events: EventsState({
          id: const EventProgress(value: 25, claimed: {0}),
        }),
      );
      final later = monday + 7 + config.graceDays;
      final settled = p.settleExpiredEvents(config, economy, later, nowMs: now);
      expect(settled.wallet.balance, 140, reason: 'crate 1: 40 coins');
      expect(settled.inventory.count(BoosterType.hint), 1);
      expect(settled.events.progress, isEmpty);
      expect(
        identical(
          settled.settleExpiredEvents(config, economy, later, nowMs: now),
          settled,
        ),
        isTrue,
      );
    });

    test('running events and the grace period are left alone', () {
      final id = reactorId(monday);
      final p = player(
        events: EventsState({id: const EventProgress(value: 25)}),
      );
      expect(
        identical(
          p.settleExpiredEvents(config, economy, monday + 8, nowMs: now),
          p,
        ),
        isTrue,
      );
    });

    test('progress for unknown events is dropped', () {
      final p = player(
        events: const EventsState({'gone-1': EventProgress(value: 3)}),
      );
      expect(
        p
            .settleExpiredEvents(config, economy, monday, nowMs: now)
            .events
            .progress,
        isEmpty,
      );
    });
  });

  group('EventsState json', () {
    test('round-trips', () {
      const s = EventsState({
        'reactor-1': EventProgress(value: 4, claimed: {1, 0}),
      });
      expect(EventsState.fromJson(s.toJson()), s);
      expect(s.toJson(), {
        'reactor-1': {
          'value': 4,
          'claimed': [0, 1],
        },
      });
    });
  });
}
