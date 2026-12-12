import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/solver/solver.dart';

/// Human-reviewable difficulty facts about a level (GDD §9 difficulty
/// factors). Derived from the start board and a verified solution, so they
/// can always be recomputed and checked.
final class DifficultyMetrics {
  const DifficultyMetrics({
    required this.solutionCost,
    required this.rotatableTiles,
    required this.misorientedCircuitTiles,
    required this.circuitTiles,
    required this.junctions,
    required this.lockedTiles,
    required this.emptyCells,
    required this.receivers,
    required this.channels,
  });

  /// Measures [puzzle] (the start) against its verified [solution].
  factory DifficultyMetrics.measure(CircuitPuzzle puzzle, Board solution) {
    final start = puzzle.board;
    final analysis = CircuitAnalyzer.analyze(puzzle.withBoard(solution));
    var circuit = 0;
    var misoriented = 0;
    var junctions = 0;
    for (final position in start.positions) {
      if (!analysis.isPowered(position)) continue;
      circuit++;
      final solved = solution.tileAt(position);
      if (start.tileAt(position).ports != solved.ports) misoriented++;
      if (solved.ports.count >= 3) junctions++;
    }
    return DifficultyMetrics(
      solutionCost: rotationCost(start, solution),
      rotatableTiles: start.tiles.where((t) => t.rotatesMeaningfully).length,
      misorientedCircuitTiles: misoriented,
      circuitTiles: circuit,
      junctions: junctions,
      lockedTiles: start.tiles.where((t) => t.locked).length,
      emptyCells: start.tiles.where((t) => t.type == TileType.empty).length,
      receivers: puzzle.receivers.where((r) => r.required).length,
      channels: {for (final s in puzzle.sources) s.channel}.length,
    );
  }

  final int solutionCost;
  final int rotatableTiles;
  final int misorientedCircuitTiles;

  /// Tiles carrying power in the solution.
  final int circuitTiles;

  /// Powered tees and crosses in the solution.
  final int junctions;
  final int lockedTiles;
  final int emptyCells;
  final int receivers;
  final int channels;

  /// A single comparable number for ordering and reports (not a gameplay
  /// value): weighted sum of the factors above.
  int get score =>
      solutionCost * 2 +
      misorientedCircuitTiles +
      receivers * 3 +
      (channels - 1) * 6 +
      junctions * 2 +
      lockedTiles +
      rotatableTiles ~/ 4;

  Map<String, int> toJson() => {
    'solutionCost': solutionCost,
    'rotatableTiles': rotatableTiles,
    'misorientedCircuitTiles': misorientedCircuitTiles,
    'circuitTiles': circuitTiles,
    'junctions': junctions,
    'lockedTiles': lockedTiles,
    'emptyCells': emptyCells,
    'receivers': receivers,
    'channels': channels,
  };

  @override
  bool operator ==(Object other) =>
      other is DifficultyMetrics &&
      other.solutionCost == solutionCost &&
      other.rotatableTiles == rotatableTiles &&
      other.misorientedCircuitTiles == misorientedCircuitTiles &&
      other.circuitTiles == circuitTiles &&
      other.junctions == junctions &&
      other.lockedTiles == lockedTiles &&
      other.emptyCells == emptyCells &&
      other.receivers == receivers &&
      other.channels == channels;

  @override
  int get hashCode => Object.hash(
    solutionCost,
    rotatableTiles,
    misorientedCircuitTiles,
    circuitTiles,
    junctions,
    lockedTiles,
    emptyCells,
    receivers,
    channels,
  );
}
