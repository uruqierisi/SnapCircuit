import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/generation/seeded_random.dart';

void main() {
  test('matches mulberry32 reference vectors', () {
    // Reference values from the canonical JavaScript mulberry32.
    const vectors = {
      0: [1144304738, 1416247, 958946056],
      1: [2693262067, 11749833, 2265367787],
      42: [2581720956, 1925393290, 3661312704],
      123456789: [1107202814, 4169434471, 3372958138],
    };
    for (final MapEntry(key: seed, value: expected) in vectors.entries) {
      final random = SeededRandom(seed);
      expect([for (var i = 0; i < 3; i++) random.nextUint32()], expected);
    }
  });

  test('nextInt stays in range and covers it', () {
    final random = SeededRandom(7);
    final seen = <int>{};
    for (var i = 0; i < 2000; i++) {
      final value = random.nextInt(6);
      expect(value, inInclusiveRange(0, 5));
      seen.add(value);
    }
    expect(seen, hasLength(6));
    expect(SeededRandom(1).nextInt(1), 0);
  });

  test('nextInt rejects invalid bounds', () {
    expect(() => SeededRandom(1).nextInt(0), throwsRangeError);
    expect(() => SeededRandom(1).nextInt(-3), throwsRangeError);
    expect(() => SeededRandom(1).nextInt(0x100000001), throwsRangeError);
  });

  test('shuffled is a deterministic permutation that keeps the input', () {
    final input = List.generate(20, (i) => i);
    final a = SeededRandom(9).shuffled(input);
    final b = SeededRandom(9).shuffled(input);
    expect(a, b);
    expect(a.toSet(), input.toSet());
    expect(a, isNot(input));
    expect(input, List.generate(20, (i) => i));
  });

  test('pick and nextBool', () {
    final random = SeededRandom(3);
    expect(['x', 'y'], contains(random.pick(['x', 'y'])));
    expect(() => random.pick(<int>[]), throwsStateError);
    final bools = {for (var i = 0; i < 64; i++) random.nextBool()};
    expect(bools, {true, false});
  });
}
