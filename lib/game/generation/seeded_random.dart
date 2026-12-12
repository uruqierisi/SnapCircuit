/// Deterministic 32-bit PRNG (mulberry32) for reproducible generation.
///
/// `dart:math` `Random(seed)` does not promise the same sequence across SDK
/// versions or platforms. Campaign levels and daily challenges must be
/// identical everywhere and forever for a given seed and generator version,
/// so the algorithm is implemented here and pinned by reference vectors.
final class SeededRandom {
  SeededRandom(int seed) : _state = seed & _mask32;

  static const int _mask32 = 0xFFFFFFFF;
  static const int _range = 0x100000000;

  int _state;

  /// Next unsigned 32-bit value.
  int nextUint32() {
    _state = (_state + 0x6D2B79F5) & _mask32;
    var t = _state;
    t = _imul(t ^ (t >>> 15), t | 1);
    t = ((t + _imul(t ^ (t >>> 7), t | 61)) & _mask32) ^ t;
    return (t ^ (t >>> 14)) & _mask32;
  }

  /// Uniform integer in `[0, max)` (rejection sampling, no modulo bias).
  int nextInt(int max) {
    if (max <= 0 || max > _range) {
      throw RangeError.range(max, 1, _range, 'max');
    }
    final limit = _range - _range % max;
    var value = nextUint32();
    while (value >= limit) {
      value = nextUint32();
    }
    return value % max;
  }

  bool nextBool() => nextUint32() & 1 == 1;

  /// A new list with [items] in random order (Fisher–Yates).
  List<T> shuffled<T>(Iterable<T> items) {
    final list = List.of(items);
    for (var i = list.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final tmp = list[i];
      list[i] = list[j];
      list[j] = tmp;
    }
    return list;
  }

  /// A random element of [items]. Throws a [StateError] if empty.
  T pick<T>(List<T> items) {
    if (items.isEmpty) throw StateError('Cannot pick from an empty list');
    return items[nextInt(items.length)];
  }

  /// Low 32 bits of a × b using 16-bit halves, so every intermediate stays
  /// below 2^34 and is exact on native ints and on web doubles alike.
  static int _imul(int a, int b) {
    final aHi = (a >>> 16) & 0xFFFF;
    final aLo = a & 0xFFFF;
    final bHi = (b >>> 16) & 0xFFFF;
    final bLo = b & 0xFFFF;
    final cross = ((aHi * bLo + aLo * bHi) & 0xFFFF) * 0x10000;
    return (aLo * bLo + cross) & _mask32;
  }
}
