import 'package:snap_circuit/game/circuit/direction.dart';
import 'package:snap_circuit/game/circuit/grid_position.dart';

/// Where a terminal (power source or receiver) attaches to the board.
///
/// Terminals sit outside the grid next to a boundary [cell], on its [side]
/// (V5 layout). The cell connects to the terminal only if it exposes a port
/// toward [side].
final class TerminalAnchor {
  const TerminalAnchor(this.cell, this.side);

  final GridPosition cell;
  final Direction side;

  @override
  bool operator ==(Object other) =>
      other is TerminalAnchor && other.cell == cell && other.side == side;

  @override
  int get hashCode => Object.hash(cell, side);

  @override
  String toString() => '$cell${side.code}';
}
