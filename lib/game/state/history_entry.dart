import 'package:snap_circuit/game/circuit/circuit.dart';

/// One step of an attempt's undo history (GDD §12 Undo).
sealed class HistoryEntry {
  const HistoryEntry();
}

/// A player tap that rotated [position] away from [previous].
final class ManualRotation extends HistoryEntry {
  const ManualRotation({
    required this.position,
    required this.previous,
    required this.charged,
  });

  final GridPosition position;

  /// The tile before the tap (restored by undo).
  final Tile previous;

  /// Whether the tap cost a move (false when a Free Turn paid for it).
  final bool charged;

  @override
  bool operator ==(Object other) =>
      other is ManualRotation &&
      other.position == position &&
      other.previous == previous &&
      other.charged == charged;

  @override
  int get hashCode => Object.hash(position, previous, charged);
}

/// A booster changed the board (Hammer, Shuffle). Undo never crosses it.
final class HistoryBarrier extends HistoryEntry {
  const HistoryBarrier();

  @override
  bool operator ==(Object other) => other is HistoryBarrier;

  @override
  int get hashCode => 0;
}
