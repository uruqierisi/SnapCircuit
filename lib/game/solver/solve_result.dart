import 'package:snap_circuit/game/circuit/circuit.dart';

/// How much the solver established about a puzzle (GDD §16.2).
enum SolveStatus {
  /// A verified solution was found and the search proved no cheaper one
  /// exists.
  optimal,

  /// A verified solution was found, but the search stopped early, so its cost
  /// is only an upper bound.
  feasible,

  /// The search was exhaustive and proved that no solution exists.
  unsolvable,

  /// The search stopped at its node limit before finding any solution. This
  /// does **not** prove the puzzle unsolvable.
  unknown,
}

/// Outcome of one solver run.
final class SolveResult {
  const SolveResult({
    required this.status,
    required this.nodesExplored,
    this.solution,
    this.cost,
  }) : assert(
         (solution == null) == (cost == null),
         'solution and cost go together',
       );

  final SolveStatus status;

  /// A board whose orientations solve the puzzle (verified with
  /// `CircuitAnalyzer`), or null if none was found.
  final Board? solution;

  /// Clockwise taps needed to reach [solution] from the input board.
  final int? cost;

  /// Search nodes visited (deterministic for a given input and limit).
  final int nodesExplored;

  bool get hasSolution => solution != null;

  /// Whether [cost] is a proven minimum rather than an upper bound.
  bool get costIsProvenMinimum => status == SolveStatus.optimal;

  @override
  String toString() =>
      'SolveResult(${status.name}, cost: $cost, nodes: $nodesExplored)';
}
