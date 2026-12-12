import 'package:snap_circuit/game/circuit/direction.dart';

/// A cell coordinate. Row 0 is the top row, column 0 the left column.
final class GridPosition {
  const GridPosition(this.row, this.col);

  final int row;
  final int col;

  /// The neighbouring position one step toward [direction]. It may lie
  /// outside the board.
  GridPosition step(Direction direction) =>
      GridPosition(row + direction.rowDelta, col + direction.colDelta);

  @override
  bool operator ==(Object other) =>
      other is GridPosition && other.row == row && other.col == col;

  @override
  int get hashCode => Object.hash(row, col);

  @override
  String toString() => '($row,$col)';
}
