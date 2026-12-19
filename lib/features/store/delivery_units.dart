import 'package:snap_circuit/features/rewards/reward_art.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';

/// One inventory counter the delivery updates ("UNDO 0 → 3"); [line] is
/// the index of its reward line.
typedef DeliveryCount = ({String label, int from, int to, int line});

/// One item rolling out of the delivery machine (Phase 18C Part 2): a
/// pack of 3 Hints is three units, so its counter ticks 0 → 1 → 2 → 3.
/// [line] is the index of its reward line, [of] how many units that line
/// has.
typedef DeliveryUnit = ({RewardLine reward, int line, int of});

/// The units for [lines]: each booster as many times as it was bought
/// (at most [perLine]); coins and lives arrive as one. At most [max].
List<DeliveryUnit> deliveryUnits(
  List<RewardLine> lines, {
  int perLine = 5,
  int max = 8,
}) {
  final units = <DeliveryUnit>[];
  for (final (i, l) in lines.indexed) {
    final n = switch (l) {
      BoosterLine(:final amount) => amount.clamp(1, perLine),
      CoinsLine() || LivesLine() => 1,
    };
    for (var k = 0; k < n && units.length < max; k++) {
      units.add((reward: l, line: i, of: n));
    }
  }
  return List.unmodifiable(units);
}

/// The counters a purchase updates, from the saved states.
List<DeliveryCount> deliveryCounts(
  List<RewardLine> lines, {
  required int Function(RewardLine line) before,
  required int Function(RewardLine line) after,
}) => [
  for (final (i, l) in lines.indexed)
    if (l is! CoinsLine)
      (label: RewardArt.label(l), from: before(l), to: after(l), line: i),
];

/// What counter [c] shows once [arrived] of its line's [units] are out.
int deliveryShown(DeliveryCount c, int arrived, int units) =>
    units <= 0 ? c.to : c.from + ((c.to - c.from) * arrived / units).round();
