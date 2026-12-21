import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/ads/ad_state.dart';
import 'package:snap_circuit/game/cosmetics/cosmetics_state.dart';
import 'package:snap_circuit/game/events/events_state.dart';
import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/game/progression/overcharge_state.dart';
import 'package:snap_circuit/game/progression/player_profile.dart';
import 'package:snap_circuit/game/purchases/purchase_ledger.dart';
import 'package:snap_circuit/game/save/save_format_exception.dart';
import 'package:snap_circuit/game/save/save_migrations.dart';

void main() {
  test('the current version passes through unchanged', () {
    final json = <String, Object?>{'saveVersion': currentSaveVersion, 'a': 1};
    expect(migrateSave(json), json);
  });

  test('v1 → v2 adds an empty inventory and zero booster counters', () {
    expect(saveMigrations.keys, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]);
    final idle = migrateSave({'saveVersion': 1, 'active': null}, target: 2);
    expect(idle, {
      'saveVersion': 2,
      'active': null,
      'inventory': <String, Object?>{},
    });
    final playing = migrateSave({
      'saveVersion': 1,
      'active': {'undosUsed': 2},
    }, target: 2);
    expect(playing['active'], {
      'undosUsed': 2,
      'shufflesUsed': 0,
      'boostersUsed': 0,
    });
  });

  test('v2 → v3 adds an empty profile with zero lifetime counters', () {
    final up = migrateSave({'saveVersion': 2, 'active': null}, target: 3);
    expect(up['saveVersion'], 3);
    expect(up['profile'], {'badge': null, 'stats': PlayerStats.zero.toJson()});
  });

  test('v3 → v4 adds empty daily systems', () {
    final up = migrateSave({'saveVersion': 3, 'active': null}, target: 4);
    expect(up['saveVersion'], 4);
    expect(up['daily'], DailyState.empty.toJson());
  });

  test('v4 → v5 adds empty event progress', () {
    final up = migrateSave({'saveVersion': 4, 'active': null}, target: 5);
    expect(up['saveVersion'], 5);
    expect(up['events'], EventsState.empty.toJson());
  });

  test('v5 → v6 adds empty ad progress', () {
    final up = migrateSave({'saveVersion': 5, 'active': null}, target: 6);
    expect(up['saveVersion'], 6);
    expect(up['ads'], AdState.empty.toJson());
    expect(AdState.fromJson(up['ads']), AdState.empty);
  });

  test('v6 → v7 leaves celebrations unrecorded for the codec to fill', () {
    final up = migrateSave({'saveVersion': 6, 'active': null}, target: 7);
    expect(up['saveVersion'], 7);
    expect(up.containsKey('celebrated'), isTrue);
    expect(up['celebrated'], isNull);
  });

  test('v7 → v8 adds an empty purchase ledger', () {
    final up = migrateSave({'saveVersion': 7, 'active': null}, target: 8);
    expect(up['saveVersion'], 8);
    expect(PurchaseLedger.fromJson(up['purchases']), PurchaseLedger.empty);
  });

  test('v9 → v10 adds empty cosmetics and keeps everything else', () {
    final before = {
      'saveVersion': 9,
      'wallet': {'balance': 4321, 'appliedIds': <Object?>[]},
      'active': null,
    };
    final up = migrateSave(before, target: 10);
    expect(up['saveVersion'], 10);
    expect(up['wallet'], before['wallet']);
    expect(
      CosmeticsState.fromJson(up['cosmetics']! as Map<String, Object?>),
      CosmeticsState.empty,
    );
  });

  test('v10 → v11 adds no rewarded stars and keeps everything else', () {
    final before = {
      'saveVersion': 10,
      'progress': {
        'unlockedLevel': 7,
        'bestStars': {'c001': 3},
        'attemptCounter': 9,
      },
      'wallet': {'balance': 4321, 'appliedIds': <Object?>[]},
      'active': null,
    };
    final up = migrateSave(before, target: 11);
    expect(up['saveVersion'], 11);
    expect(up['wallet'], before['wallet']);
    expect(up['progress'], {
      'unlockedLevel': 7,
      'bestStars': {'c001': 3},
      'attemptCounter': 9,
      'rewardedStars': <String, Object?>{},
    });
  });

  test('migrations run in order and stamp each version', () {
    final calls = <int>[];
    final migrations = <int, SaveMigration>{
      1: (j) {
        calls.add(1);
        return {...j, 'coins': j['gold']}..remove('gold');
      },
      2: (j) {
        calls.add(2);
        return {...j, 'lives': 5};
      },
    };
    final upgraded = migrateSave(
      {'saveVersion': 1, 'gold': 7},
      target: 3,
      migrations: migrations,
    );
    expect(calls, [1, 2]);
    expect(upgraded, {'saveVersion': 3, 'coins': 7, 'lives': 5});
  });

  test('a missing step, a future or an invalid version fails clearly', () {
    expect(
      () => migrateSave({'saveVersion': 1}, target: 2, migrations: const {}),
      throwsA(isA<SaveFormatException>()),
    );
    expect(
      () => migrateSave({'saveVersion': currentSaveVersion + 1}),
      throwsA(isA<SaveFormatException>()),
    );
    expect(
      () => migrateSave({'saveVersion': 0}),
      throwsA(isA<SaveFormatException>()),
    );
    expect(() => migrateSave({}), throwsA(isA<SaveFormatException>()));
  });

  test(
    'v11 → v12 adds an empty OVERCHARGE streak and changes nothing else',
    () {
      final v11 = <String, Object?>{
        'saveVersion': 11,
        'progress': {
          'unlockedLevel': 4,
          'bestStars': {'c001': 3},
          'attemptCounter': 9,
          'rewardedStars': {'c001': 3, 'c002': 3},
        },
        'active': {'undosUsed': 1},
      };
      final up = migrateSave(v11, target: 12);
      expect(up['saveVersion'], 12);
      expect(up['overcharge'], OverchargeState.empty.toJson());
      expect(up['progress'], v11['progress']);
      expect(up['active'], v11['active']);
    },
  );
}
