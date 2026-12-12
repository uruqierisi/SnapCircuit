import 'dart:isolate';

import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/solver/branch_and_bound.dart';
import 'package:snap_circuit/game/solver/search_model.dart';
import 'package:snap_circuit/game/solver/solve_result.dart';

/// Deterministic resource limits for one solver run.
///
/// Limits count search nodes, not wall-clock time, so the same input and
/// limit always produce the same result on every device (GDD §16.2).
final class SolverLimits {
  const SolverLimits({this.maxNodes = defaultMaxNodes})
    : assert(maxNodes > 0, 'maxNodes must be positive');

  /// Generous default for tools and tests. Interactive features (hints,
  /// Phase 7) pick a much lower limit and fall back to the stored witness,
  /// because time per node grows with board size (D-039).
  static const int defaultMaxNodes = 200000;

  final int maxNodes;
}

/// Finds orientations that power every required receiver, minimising the
/// number of clockwise taps from the puzzle's current board.
///
/// Works from any board state, including boards changed by the player.
/// Algorithm: depth-first branch and bound over tile orientations with
/// (1) channel-conflict pruning: channel sets only grow as tiles are fixed,
/// (2) sealed-component pruning, and (3) a path-cost lower bound: the
/// cheapest receiver-to-source route under per-tile rotation costs, which
/// also proves infeasibility when no route exists. Every reported solution
/// is re-verified with [CircuitAnalyzer].
abstract final class CircuitSolver {
  /// Bumped whenever results for the same input could change.
  static const int version = 1;

  /// Solves [puzzle] synchronously. With [optimize] false the search stops
  /// at the first verified solution (fast path for hints).
  static SolveResult solve(
    CircuitPuzzle puzzle, {
    SolverLimits limits = const SolverLimits(),
    bool optimize = true,
  }) {
    final model = SearchModel.build(puzzle);
    if (model == null) {
      // A required receiver's cell can never face it.
      return const SolveResult(
        status: SolveStatus.unsolvable,
        nodesExplored: 0,
      );
    }
    return BranchAndBound(model, limits.maxNodes, optimize: optimize).run();
  }

  /// Runs [solve] on a background isolate so it never blocks the UI thread.
  static Future<SolveResult> solveInBackground(
    CircuitPuzzle puzzle, {
    SolverLimits limits = const SolverLimits(),
    bool optimize = true,
  }) => Isolate.run(() => solve(puzzle, limits: limits, optimize: optimize));
}
