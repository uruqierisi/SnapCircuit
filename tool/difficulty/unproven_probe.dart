import 'package:snap_circuit/game/levels/levels.dart';
import 'package:snap_circuit/game/solver/solver.dart';

/// Result of re-solving one level whose stored cost is not proven minimal,
/// with a larger, capped node budget. Audit-only: nothing is written back.
final class ProbeResult {
  const ProbeResult({
    required this.number,
    required this.storedStatus,
    required this.storedCost,
    required this.status,
    required this.cost,
    required this.nodes,
    required this.millis,
  });

  final int number;
  final String storedStatus;
  final int storedCost;
  final SolveStatus status;

  /// Cost the probe found, or null if it found none within its cap.
  final int? cost;
  final int nodes;
  final int millis;

  /// The probe proved the minimum and it is below the stored witness.
  bool get witnessNotOptimal =>
      status == SolveStatus.optimal && (cost ?? storedCost) < storedCost;
}

/// Re-solves [level] from its start board with at most [maxNodes] nodes.
ProbeResult probe(LevelDefinition level, int maxNodes) {
  final watch = Stopwatch()..start();
  final result = CircuitSolver.solve(
    level.puzzle,
    limits: SolverLimits(maxNodes: maxNodes),
  );
  return ProbeResult(
    number: level.number,
    storedStatus: level.validation.solverStatus,
    storedCost: level.solution.cost,
    status: result.status,
    cost: result.cost,
    nodes: result.nodesExplored,
    millis: watch.elapsedMilliseconds,
  );
}
