import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/ads/ad_state.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/cosmetics/cosmetic_catalog.dart';
import 'package:snap_circuit/game/cosmetics/cosmetics_state.dart';
import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/events/events_state.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/milestones/milestones.dart';
import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/game/progression/overcharge_state.dart';
import 'package:snap_circuit/game/progression/player_profile.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/purchases/purchase_ledger.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/game/save/save_format_exception.dart';
import 'package:snap_circuit/game/save/save_migrations.dart';
import 'package:snap_circuit/game/state/history_entry.dart';
import 'package:snap_circuit/game/state/session_phase.dart';

import '../progression/player_fixtures.dart';
import 'save_fixtures.dart';

void main() {
  final campaign = smallCampaign();
  const fixturePath = 'test/fixtures/saves/v1_mid_attempt.json';
  const v2Path = 'test/fixtures/saves/v2_inventory_mid_attempt.json';
  const v3Path = 'test/fixtures/saves/v3_profile_mid_attempt.json';
  const v4Path = 'test/fixtures/saves/v4_daily_mid_attempt.json';
  const v5Path = 'test/fixtures/saves/v5_events_mid_attempt.json';
  const v6Path = 'test/fixtures/saves/v6_ads_mid_attempt.json';
  const v7Path = 'test/fixtures/saves/v7_celebrations_mid_attempt.json';
  const v8Path = 'test/fixtures/saves/v8_purchases_mid_attempt.json';
  const v9Path = 'test/fixtures/saves/v9_rewards_mid_attempt.json';
  const v10Path = 'test/fixtures/saves/v10_cosmetics_mid_attempt.json';
  const v11Path = 'test/fixtures/saves/v11_reset_rewarded_mid_attempt.json';
  const v12Path = 'test/fixtures/saves/v12_overcharge_mid_attempt.json';

  Map<String, Object?> json() =>
      jsonDecode(SaveCodec.encodeText(midAttemptPlayer()))
          as Map<String, Object?>;

  /// Re-encodes as the migrated document; `celebrated` (null after the
  /// v7 migration) is filled from the reached milestones.
  void expectMigrated(PlayerState state, String text) {
    final encoded = SaveCodec.encode(state);
    expect(encoded['celebrated'], isA<List<Object?>>());
    expect({
      ...encoded,
      'celebrated': null,
    }, migrateSave(jsonDecode(text) as Map<String, Object?>));
  }

  Matcher failsAt(String path) =>
      throwsA(isA<SaveFormatException>().having((e) => e.path, 'path', path));

  void expectSameState(PlayerState a, PlayerState b) {
    expect(a.progress, b.progress);
    expect(a.wallet, b.wallet);
    expect(a.lives, b.lives);
    final sa = a.active;
    final sb = b.active;
    expect(sa?.attemptId, sb?.attemptId);
    expect(sa?.puzzle, sb?.puzzle);
    expect(sa?.movesUsed, sb?.movesUsed);
    expect(sa?.moveBudget, sb?.moveBudget);
    expect(sa?.phase.code, sb?.phase.code);
    expect(sa?.history, sb?.history);
    expect(sa?.undosUsed, sb?.undosUsed);
    expect(sa?.freeTurnArmed, sb?.freeTurnArmed);
    expect(sa?.meaningfulAction, sb?.meaningfulAction);
    expect(sa?.shufflesUsed, sb?.shufflesUsed);
    expect(sa?.boostersUsed, sb?.boostersUsed);
    expect(a.inventory, b.inventory);
  }

  test('a mid-attempt player round-trips', () {
    final player = midAttemptPlayer();
    final loaded = SaveCodec.decodeText(SaveCodec.encodeText(player), campaign);
    expect(loaded.discardedAttempt, isFalse);
    expectSameState(loaded.state, player);
    expect(loaded.state.active!.phase, isA<Paused>());
    expect(loaded.state.active!.history.length, 2);
  });

  test('the committed v1 fixture still decodes and re-encodes identically', () {
    final file = File(fixturePath);
    final text = file.readAsStringSync();
    final loaded = SaveCodec.decodeText(text, campaign);
    expectSameState(loaded.state, midAttemptPlayer());
    // It is written back as v2: the v1 document plus the v2 defaults.
    expectMigrated(loaded.state, text);
  });

  test('the committed v2 fixture decodes and re-encodes as migrated', () {
    final text = File(v2Path).readAsStringSync();
    final loaded = SaveCodec.decodeText(text, campaign);
    expect(loaded.state.inventory.count(BoosterType.hint), 2);
    expect(loaded.state.inventory.count(BoosterType.hammer), 1);
    expect(loaded.state.active!.shufflesUsed, 1);
    expect(loaded.state.active!.boostersUsed, 3);
    expect(loaded.state.profile, PlayerProfile.empty);
    expectMigrated(loaded.state, text);
  });

  test('the committed v3 fixture decodes and re-encodes as migrated', () {
    final text = File(v3Path).readAsStringSync();
    final loaded = SaveCodec.decodeText(text, campaign);
    expect(loaded.state.profile.badge, DeviceModel.lamp);
    expect(loaded.state.profile.stats.wins, 12);
    expect(loaded.state.profile.stats.purchases, 2);
    expect(loaded.state.daily, DailyState.empty);
    expectMigrated(loaded.state, text);
  });

  test('the committed v4 fixture decodes and re-encodes as migrated', () {
    final text = File(v4Path).readAsStringSync();
    final loaded = SaveCodec.decodeText(text, campaign);
    expect(loaded.state.daily.claims, 9);
    expect(loaded.state.daily.activeDays, [20431, 20433, 20435]);
    expect(loaded.state.daily.challengeWins, 2);
    expect(loaded.state.profile.badge, DeviceModel.lamp);
    expect(loaded.state.events, EventsState.empty);
    expectMigrated(loaded.state, text);
  });

  test('the committed v5 fixture decodes and re-encodes as migrated', () {
    final text = File(v5Path).readAsStringSync();
    final loaded = SaveCodec.decodeText(text, campaign);
    expect(loaded.state.events.of('reactor-20437').value, 21);
    expect(loaded.state.events.of('reactor-20437').claimed, {0, 1});
    expect(loaded.state.events.of('perfect-20435').value, 2);
    expect(loaded.state.daily.claims, 9);
    expect(loaded.state.ads, AdState.empty);
    expectMigrated(loaded.state, text);
  });

  test('the committed v6 fixture decodes and re-encodes as migrated', () {
    final text = File(v6Path).readAsStringSync();
    final loaded = SaveCodec.decodeText(text, campaign);
    expect(loaded.state.ads.watchedOn(20437), 2);
    expect(loaded.state.ads.used('dev-a2'), isTrue);
    expect(loaded.state.ads.completions, 1);
    expect(loaded.state.events.of('reactor-20437').value, 21);
    expectMigrated(loaded.state, text);
  });

  test('the committed v7 fixture decodes and re-encodes as migrated', () {
    final text = File(v7Path).readAsStringSync();
    final loaded = SaveCodec.decodeText(text, campaign);
    expect(loaded.state.celebrated, {'device:lamp', 'sector:1'});
    expect(loaded.state.purchases, PurchaseLedger.empty);
    expect(
      SaveCodec.encode(loaded.state),
      migrateSave(jsonDecode(text) as Map<String, Object?>),
    );
  });

  test('the committed v8 fixture decodes and re-encodes migrated', () {
    final text = File(v8Path).readAsStringSync();
    final loaded = SaveCodec.decodeText(text, campaign);
    expect(loaded.state.purchases.owns('remove_ads'), isTrue);
    expect(loaded.state.purchases.transactions, hasLength(2));
    expect(loaded.state.wallet.balance, 780);
    expect(loaded.state.rewards.journey.baseline, 0);
    expect(
      SaveCodec.encode(loaded.state),
      migrateSave(jsonDecode(text) as Map<String, Object?>),
    );
  });

  test('the committed v9 fixture decodes and re-encodes migrated', () {
    final text = File(v9Path).readAsStringSync();
    final loaded = SaveCodec.decodeText(text, campaign);
    expect(loaded.state.rewards.spin.lastSection, 2);
    expect(loaded.state.rewards.seenDevices, {'lamp'});
    expect(loaded.state.cosmetics, CosmeticsState.empty);
    final before = jsonDecode(text) as Map<String, Object?>;
    expect(loaded.state.wallet.toJson(), before['wallet']);
    expect(SaveCodec.encode(loaded.state), migrateSave(before));
  });

  test('the committed v10 fixture decodes and re-encodes migrated', () {
    final text = File(v10Path).readAsStringSync();
    final loaded = SaveCodec.decodeText(text, campaign);
    expect(loaded.state.cosmetics.owned, {'frame.copper', 'world.1'});
    expect(
      loaded.state.cosmetics.equippedIn(CosmeticCategory.world),
      'world.1',
    );
    expect(loaded.state.progress.rewardedStars, isEmpty);
    final before = jsonDecode(text) as Map<String, Object?>;
    expect(SaveCodec.encode(loaded.state), migrateSave(before));
  });

  test('the committed v11 fixture (a private-reset save) migrates to v12 '
      'keeping everything, with no streak', () {
    final text = File(v11Path).readAsStringSync();
    final loaded = SaveCodec.decodeText(text, campaign);
    expect(loaded.discardedAttempt, isFalse);
    expect(loaded.state.active, isNotNull, reason: 'attempt kept');
    expect(loaded.state.progress.rewardedStars, {
      'c001': 3,
      'c002': 3,
      'c003': 2,
    });
    expect(loaded.state.progress.rewardBaseline('c003'), 2);
    expect(loaded.state.overcharge, OverchargeState.empty);
    final before = jsonDecode(text) as Map<String, Object?>;
    final after = SaveCodec.encode(loaded.state);
    expect(after, migrateSave(before));
    expect(after['saveVersion'], 12);
    for (final key in before.keys) {
      if (key == 'saveVersion') continue;
      expect(after[key], before[key], reason: '$key changed by migration');
    }
  });

  test('the committed v12 fixture decodes and re-encodes identically', () {
    final text = File(v12Path).readAsStringSync();
    final loaded = SaveCodec.decodeText(text, campaign);
    expect(
      loaded.state.overcharge,
      const OverchargeState(
        streak: 3,
        best: 4,
        grantDay: 20800,
        grantsToday: 1,
      ),
    );
    expect(loaded.state.overcharge.stage, 3);
    expect(SaveCodec.encode(loaded.state), jsonDecode(text));
  });

  test('an invalid streak is reported at its path, never reset', () {
    final json =
        jsonDecode(File(v12Path).readAsStringSync()) as Map<String, Object?>;
    for (final bad in <Object?>[
      null,
      <String, Object?>{},
      {'streak': -1, 'best': 0, 'grantDay': null, 'grantsToday': 0},
      {'streak': 4, 'best': 2, 'grantDay': null, 'grantsToday': 0},
      {'streak': 1, 'best': 1, 'grantDay': 'x', 'grantsToday': 0},
      {'streak': 1, 'best': 1, 'grantDay': null, 'grantsToday': 0, 'x': 1},
    ]) {
      expect(
        () => SaveCodec.decode({...json, 'overcharge': bad}, campaign),
        failsAt('save.overcharge'),
        reason: '$bad',
      );
    }
  });

  test('invalid rewarded stars are reported at their path', () {
    final json =
        jsonDecode(File(v11Path).readAsStringSync()) as Map<String, Object?>;
    final progress = json['progress']! as Map<String, Object?>;
    for (final bad in <Object?>[
      null,
      {'c001': 'x'},
      {'c001': 4},
    ]) {
      expect(
        () => SaveCodec.decode({
          ...json,
          'progress': {...progress, 'rewardedStars': bad},
        }, campaign),
        throwsA(isA<SaveFormatException>()),
        reason: '$bad',
      );
    }
  });

  test('invalid cosmetics are reported at their path', () {
    final json =
        jsonDecode(File(v10Path).readAsStringSync()) as Map<String, Object?>;
    for (final bad in <Object?>[
      null,
      <String, Object?>{},
      {
        'owned': ['nope'],
        'equipped': <String, Object?>{},
      },
      {
        'owned': <Object?>[],
        'equipped': {'world': 'world.1'},
      },
      {
        'owned': ['frame.copper'],
        'equipped': {'board': 'frame.copper'},
      },
    ]) {
      expect(
        () => SaveCodec.decode({...json, 'cosmetics': bad}, campaign),
        failsAt('save.cosmetics'),
        reason: '$bad',
      );
    }
  });

  test('an invalid rewards section is reported at its path', () {
    final json =
        jsonDecode(File(v9Path).readAsStringSync()) as Map<String, Object?>;
    for (final bad in <Object?>[null, 'x', <String, Object?>{}]) {
      expect(
        () => SaveCodec.decode({...json, 'rewards': bad}, campaign),
        failsAt('save.rewards'),
        reason: '$bad',
      );
    }
  });

  test('an invalid purchase ledger is refused', () {
    final json =
        jsonDecode(File(v8Path).readAsStringSync()) as Map<String, Object?>;
    for (final bad in <Object?>[
      null,
      <String, Object?>{'transactions': 'x', 'entitlements': <Object?>[]},
      <String, Object?>{
        'transactions': <Object?>[1],
        'entitlements': <Object?>[],
      },
      <String, Object?>{
        'transactions': <Object?>[],
        'entitlements': <Object?>[],
        'paid': true,
      },
    ]) {
      expect(
        () => SaveCodec.decode({...json, 'purchases': bad}, campaign),
        failsAt('save.purchases'),
        reason: '$bad',
      );
    }
  });

  test('a migrated save marks reached milestones as already presented', () {
    final real = Campaign.parse(
      File('assets/levels/campaign_v1.json').readAsStringSync(),
    );
    final json =
        jsonDecode(File(v6Path).readAsStringSync()) as Map<String, Object?>;
    final ahead = {
      ...json,
      'progress': {
        'unlockedLevel': 12,
        'bestStars': {for (var n = 1; n <= 11; n++) real.byNumber(n)!.id: 2},
        'attemptCounter': 20,
      },
      'active': null,
    };
    final loaded = SaveCodec.decode(ahead, real);
    final reached = Milestones.achieved(
      loaded.state.progress,
      real,
      loaded.state.events,
      EventConfig.standard,
    ).map((m) => m.key).toSet();
    expect(reached, containsAll(['device:lamp', 'sector:1']));
    expect(loaded.state.celebrated, reached);
  });

  test('an invalid celebrated list is reported at its path', () {
    final json =
        jsonDecode(File(v7Path).readAsStringSync()) as Map<String, Object?>;
    for (final bad in <Object?>[
      'device:lamp',
      [1],
      <String, Object?>{},
    ]) {
      expect(
        () => SaveCodec.decode({...json, 'celebrated': bad}, campaign),
        failsAt('save.celebrated'),
        reason: '$bad',
      );
    }
  });

  test('an invalid ads section is reported at its path', () {
    final json =
        jsonDecode(File(v6Path).readAsStringSync()) as Map<String, Object?>;
    for (final bad in <Object?>[
      [],
      {'watched': -1, 'tokens': <String, Object?>{}, 'completions': 0},
      {
        'watched': 0,
        'tokens': {'x': 'today'},
        'completions': 0,
      },
    ]) {
      expect(
        () => SaveCodec.decode({...json, 'ads': bad}, campaign),
        failsAt('save.ads'),
        reason: '$bad',
      );
    }
  });

  test('an invalid events section is reported at its path', () {
    final json =
        jsonDecode(File(v5Path).readAsStringSync()) as Map<String, Object?>;
    for (final bad in <Object?>[
      [],
      {
        'reactor-1': {'value': -1, 'claimed': <Object?>[]},
      },
      {
        'reactor-1': {
          'value': 3,
          'claimed': [0, 0],
        },
      },
      {
        'reactor-1': {'value': 3},
      },
    ]) {
      expect(
        () => SaveCodec.decode({...json, 'events': bad}, campaign),
        throwsA(
          isA<SaveFormatException>().having(
            (e) => e.path,
            'path',
            'save.events',
          ),
        ),
        reason: '$bad',
      );
    }
  });

  test('an invalid daily section is reported at its path', () {
    final text = File(v4Path).readAsStringSync();
    final json = jsonDecode(text) as Map<String, Object?>;
    final daily = json['daily']! as Map<String, Object?>;
    expect(
      () => SaveCodec.decode({
        ...json,
        'daily': {...daily, 'claims': -2},
      }, campaign),
      throwsA(
        isA<SaveFormatException>().having((e) => e.path, 'path', 'save.daily'),
      ),
    );
  });

  test('an invalid profile is reported at its path', () {
    final bad = <Map<String, Object?>>[
      {'badge': 'source', 'stats': PlayerStats.zero.toJson()},
      {'badge': 7, 'stats': PlayerStats.zero.toJson()},
      {'badge': null},
      {
        'badge': null,
        'stats': {...PlayerStats.zero.toJson(), 'wins': -1},
      },
      {
        'badge': null,
        'stats': {...PlayerStats.zero.toJson(), 'extra': 0},
      },
    ];
    for (final p in bad) {
      final j = json()..['profile'] = p;
      expect(() => SaveCodec.decode(j, campaign), failsAt('save.profile'));
    }
  });

  test('an invalid inventory is reported at its path', () {
    final j = json()..['inventory'] = {'laser': 1};
    expect(() => SaveCodec.decode(j, campaign), failsAt('save.inventory'));
    final k = json()..['inventory'] = {'hint': -1};
    expect(() => SaveCodec.decode(k, campaign), failsAt('save.inventory'));
  });

  test('won and barrier entries round-trip', () {
    final player = midAttemptPlayer();
    final session = player.active!;
    final won = playWitness(accepted(session.resume()), campaign.levels[2]);
    expect(won.phase, isA<Won>());
    final withBarrier = PlayerState(
      progress: player.progress,
      wallet: player.wallet,
      lives: player.lives,
      active: won,
    );
    final text = SaveCodec.encodeText(withBarrier);
    expect(text, contains('"won"'));
    final back = SaveCodec.decodeText(text, campaign).state.active!;
    expect((back.phase as Won).stars, (won.phase as Won).stars);

    final j = jsonDecode(text) as Map<String, Object?>;
    final active = j['active']! as Map<String, Object?>;
    active['phase'] = 'playing';
    active['wonStars'] = null;
    (active['history']! as List<Object?>).add({'type': 'barrier'});
    final barred = SaveCodec.decode(j, campaign).state.active!;
    expect(barred.history.last, isA<HistoryBarrier>());
    expect(barred.canUndo, isFalse);
  });

  test('an attempt that no longer fits its level is dropped, not fatal', () {
    final j = json();
    final active = j['active']! as Map<String, Object?>;
    active['levelId'] = 'c099';
    final gone = SaveCodec.decode(j, campaign);
    expect(gone.state.active, isNull);
    expect(gone.discardedAttempt, isTrue);
    expect(gone.state.wallet.balance, midAttemptPlayer().wallet.balance);

    final reshaped = json();
    ((reshaped['active']! as Map<String, Object?>)['tiles']! as List<Object?>)
        .removeLast();
    expect(SaveCodec.decode(reshaped, campaign).discardedAttempt, isTrue);

    final relocked = json();
    final tiles =
        (relocked['active']! as Map<String, Object?>)['tiles']!
            as List<Object?>;
    tiles[0] = (tiles[0]! as String).replaceFirst(
      RegExp('^([A-Z][0-3])'),
      r'$1L',
    );
    expect(SaveCodec.decode(relocked, campaign).discardedAttempt, isTrue);
  });

  test('unlocked level is clamped to a shorter campaign', () {
    final j = json();
    (j['progress']! as Map<String, Object?>)['unlockedLevel'] = 50;
    expect(SaveCodec.decode(j, campaign).state.progress.unlockedLevel, 3);
  });

  group('rejects', () {
    void expectRejected(
      void Function(Map<String, Object?> j) corrupt,
      String path,
    ) {
      final j = json();
      corrupt(j);
      expect(() => SaveCodec.decode(j, campaign), failsAt(path));
    }

    Map<String, Object?> part(Map<String, Object?> j, String key) =>
        j[key]! as Map<String, Object?>;

    test('non-JSON and non-object input', () {
      expect(() => SaveCodec.decodeText('{oops', campaign), failsAt('save'));
      expect(() => SaveCodec.decode([], campaign), failsAt('save'));
    });

    test('unknown or missing keys', () {
      expectRejected((j) => j['extra'] = 1, 'save.extra');
      expectRejected((j) => j.remove('lives'), 'save.lives');
      expectRejected((j) => part(j, 'wallet')['gems'] = 3, 'save.wallet.gems');
      expectRejected(
        (j) => part(j, 'active').remove('history'),
        'save.active.history',
      );
    });

    test('wrong types and ranges', () {
      expectRejected(
        (j) => part(j, 'wallet')['balance'] = -5,
        'save.wallet.balance',
      );
      expectRejected(
        (j) => part(j, 'wallet')['appliedIds'] = [1],
        'save.wallet.appliedIds[0]',
      );
      expectRejected(
        (j) => part(j, 'lives')['count'] = 'five',
        'save.lives.count',
      );
      expectRejected(
        (j) => part(j, 'progress')['bestStars'] = {'c001': 9},
        'save.progress',
      );
      expectRejected(
        (j) => part(j, 'progress')['bestStars'] = {'c001': '3'},
        'save.progress.bestStars.c001',
      );
      expectRejected(
        (j) => part(j, 'progress')['bestStars'] = [],
        'save.progress.bestStars',
      );
      expectRejected(
        (j) => part(j, 'active')['freeTurnArmed'] = 1,
        'save.active.freeTurnArmed',
      );
      expectRejected(
        (j) => part(j, 'active')['phase'] = 'dancing',
        'save.active.phase',
      );
      expectRejected(
        (j) => part(j, 'active')['phase'] = 'won',
        'save.active.phase',
      );
      expectRejected((j) => part(j, 'active')['movesUsed'] = 99, 'save.active');
      expectRejected(
        (j) => part(j, 'active')['tiles'] = 'S1',
        'save.active.tiles',
      );
      expectRejected(
        (j) => part(j, 'active')['tiles'] = [3],
        'save.active.tiles[0]',
      );
    });

    test('malformed history entries', () {
      List<Object?> history(Map<String, Object?> j) =>
          part(j, 'active')['history']! as List<Object?>;
      expectRejected(
        (j) => history(j).add({'type': 'teleport'}),
        'save.active.history[2].type',
      );
      expectRejected(
        (j) => history(j).add({'type': 'barrier', 'x': 1}),
        'save.active.history[2].x',
      );
      expectRejected(
        (j) => (history(j)[0]! as Map<String, Object?>)['previous'] = 'Q9',
        'save.active.history[0].previous',
      );
      expectRejected(
        (j) => (history(j)[0]! as Map<String, Object?>)['row'] = 40,
        'save.active',
      );
    });

    test('future and invalid versions', () {
      expectRejected((j) => j['saveVersion'] = 99, 'save.saveVersion');
      expectRejected((j) => j['saveVersion'] = 0, 'save.saveVersion');
      expectRejected((j) => j['saveVersion'] = '1', 'save.saveVersion');
    });
  });

  test('exception text names the path', () {
    expect(
      const SaveFormatException('save.x', 'bad').toString(),
      'SaveFormatException at save.x: bad',
    );
  });

  test('fixture campaign shape is stable', () {
    expect(campaign, isA<Campaign>());
    expect(campaign.levels.map((l) => l.id), ['c001', 'c002', 'c003']);
  });
}
