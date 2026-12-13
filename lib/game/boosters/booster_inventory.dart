import 'package:snap_circuit/game/boosters/booster_type.dart';

/// Boosters the player owns (from daily rewards, crates or the store).
/// Owned boosters are used before coins (GDD §12). Counts never go below
/// zero and are capped, so a bug or a replayed grant cannot inflate them.
final class BoosterInventory {
  BoosterInventory([Map<BoosterType, int> counts = const {}])
    : _counts = Map.unmodifiable({
        for (final e in counts.entries)
          if (e.value > 0) e.key: e.value > maxPerType ? maxPerType : e.value,
      }) {
    for (final e in counts.entries) {
      if (e.value < 0) throw ArgumentError.value(e.value, e.key.code);
    }
  }

  static final BoosterInventory empty = BoosterInventory();

  /// Upper bound per booster type.
  static const int maxPerType = 99;

  final Map<BoosterType, int> _counts;

  int count(BoosterType type) => _counts[type] ?? 0;

  bool has(BoosterType type) => count(type) > 0;

  int get total => _counts.values.fold(0, (a, b) => a + b);

  /// [amount] more of [type] (capped at [maxPerType]).
  BoosterInventory add(BoosterType type, int amount) {
    if (amount <= 0) throw ArgumentError.value(amount, 'amount');
    return BoosterInventory({..._counts, type: count(type) + amount});
  }

  /// One fewer [type], or null when none is owned.
  BoosterInventory? take(BoosterType type) {
    final n = count(type);
    if (n <= 0) return null;
    return BoosterInventory({..._counts, type: n - 1});
  }

  Map<String, Object?> toJson() => {
    for (final type in BoosterType.values)
      if (count(type) > 0) type.code: count(type),
  };

  /// Parses [toJson] output. Unknown booster codes throw a
  /// [FormatException] (the save codec reports the path).
  static BoosterInventory fromJson(Map<String, Object?> json) {
    final counts = <BoosterType, int>{};
    for (final e in json.entries) {
      final value = e.value;
      if (value is! int || value < 0) {
        throw FormatException('Invalid booster count', '${e.key}: $value');
      }
      counts[BoosterType.fromCode(e.key)] = value;
    }
    return BoosterInventory(counts);
  }

  @override
  bool operator ==(Object other) =>
      other is BoosterInventory &&
      BoosterType.values.every((t) => other.count(t) == count(t));

  @override
  int get hashCode => Object.hashAll(BoosterType.values.map(count));

  @override
  String toString() => 'BoosterInventory(${toJson()})';
}
