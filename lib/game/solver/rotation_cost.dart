import 'package:snap_circuit/game/circuit/circuit.dart';

/// Clockwise player taps needed to turn every tile of [from] into the ports
/// of the matching tile of [to].
///
/// Throws an [ArgumentError] if the boards differ in size, tile types or
/// locks, or if a target cannot be produced by tapping (for example a
/// change to a locked tile).
int rotationCost(Board from, Board to) {
  if (from.rows != to.rows || from.cols != to.cols) {
    throw ArgumentError('Boards differ in size');
  }
  var total = 0;
  for (var i = 0; i < from.cellCount; i++) {
    final a = from.tiles[i];
    final b = to.tiles[i];
    if (a.type != b.type || a.locked != b.locked) {
      throw ArgumentError('Tile $i differs in type or lock');
    }
    final turns = a.turnsToReach(b.ports);
    if (turns == null) throw ArgumentError('Tile $i cannot reach its target');
    total += turns;
  }
  return total;
}
