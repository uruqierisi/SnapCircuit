import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';

/// FNV-1a 64-bit over [bytes] with line endings normalised, so the check
/// is stable across Windows and Unix checkouts.
String _fingerprint(List<int> bytes) {
  final text = String.fromCharCodes(bytes).replaceAll('\r\n', '\n');
  var h = BigInt.parse('cbf29ce484222325', radix: 16);
  final prime = BigInt.parse('100000001b3', radix: 16);
  final mask = (BigInt.one << 64) - BigInt.one;
  for (final b in text.codeUnits) {
    h = ((h ^ BigInt.from(b)) * prime) & mask;
  }
  return h.toRadixString(16);
}

/// Phase 5.4 is visual only. These snapshots were taken from `main` before
/// the phase; any change to levels or economy fails here.
void main() {
  test('the 100 campaign levels are byte-for-byte unchanged', () {
    final bytes = File('assets/levels/campaign_v1.json').readAsBytesSync();
    expect(_fingerprint(bytes), '8825325ae13c9a07');
  });

  test('win rewards are unchanged', () {
    const e = EconomyConfig.standard;
    expect(
      [
        for (var s = 1; s <= 3; s++)
          for (var b = 0; b <= 3; b++) e.winReward(stars: s, previousBest: b),
      ],
      [20, 0, 0, 0, 30, 10, 0, 0, 40, 20, 10, 0],
    );
  });

  test('booster prices and unlock levels are unchanged', () {
    const e = EconomyConfig.standard;
    expect(
      {
        for (final t in BoosterType.values)
          t.name: (e.boosterCost(t), e.boosterUnlockLevels[t]),
      },
      {
        'hammer': (80, 12),
        'hint': (40, 5),
        'undo': (15, 3),
        'shuffle': (50, 15),
        'freeTurn': (25, 8),
      },
    );
  });
}
