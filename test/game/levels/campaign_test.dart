import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/levels/levels.dart';

import 'level_fixtures.dart';

void main() {
  Campaign twoLevels() => Campaign(
    id: 'test',
    version: 3,
    levels: [sampleLevel(1), sampleLevel(2)],
  );

  test('encode and parse round-trip', () {
    final campaign = twoLevels();
    final parsed = Campaign.parse(campaign.encode());
    expect(parsed.id, 'test');
    expect(parsed.version, 3);
    expect(parsed.levels, hasLength(2));
    expect(parsed.encode(), campaign.encode());
    expect(campaign.encode(), endsWith('}\n'));
  });

  test('looks levels up by id and number', () {
    final campaign = twoLevels();
    expect(campaign.byId('c002')?.number, 2);
    expect(campaign.byId('c404'), isNull);
    expect(campaign.byNumber(1)?.id, 'c001');
    expect(campaign.byNumber(0), isNull);
    expect(campaign.byNumber(3), isNull);
    expect(() => campaign.levels.add(sampleLevel()), throwsUnsupportedError);
  });

  group('rejects', () {
    Map<String, Object?> json() =>
        jsonDecode(twoLevels().encode()) as Map<String, Object?>;

    void expectRejected(Object? input, String path) => expect(
      () => Campaign.decode(input),
      throwsA(isA<LevelFormatException>().having((e) => e.path, 'path', path)),
    );

    test('text that is not JSON', () {
      expect(
        () => Campaign.parse('{levels: '),
        throwsA(isA<LevelFormatException>()),
      );
    });

    test('wrong top-level shape', () {
      expectRejected([], 'campaign');
      expectRejected(json()..['extra'] = 1, 'campaign.extra');
      expectRejected(json()..['schemaVersion'] = 2, 'campaign.schemaVersion');
      expectRejected(json()..['campaignId'] = '', 'campaign.campaignId');
      expectRejected(json()..['version'] = 0, 'campaign.version');
      expectRejected(json()..['levels'] = [], 'campaign.levels');
    });

    test('a level that fails validation', () {
      final j = json();
      final level =
          (j['levels']! as List<Object?>).first! as Map<String, Object?>;
      level['moveBudget'] = 1;
      expectRejected(j, 'campaign.levels');
    });

    test('duplicate ids across levels', () {
      final j = json();
      final levels = j['levels']! as List<Object?>;
      (levels[1]! as Map<String, Object?>)['id'] = 'c001';
      expectRejected(j, 'campaign.levels');
    });

    test('schema errors carry the level index', () {
      final j = json();
      ((j['levels']! as List<Object?>)[1]! as Map<String, Object?>)['rows'] =
          'three';
      expectRejected(j, 'campaign.levels[1].rows');
    });
  });

  test('booster codes parse back', () {
    for (final b in BoosterType.values) {
      expect(BoosterType.fromCode(b.code), b);
    }
    expect(() => BoosterType.fromCode('bomb'), throwsFormatException);
  });
}
