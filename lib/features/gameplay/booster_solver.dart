import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/game/boosters/booster_planner.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/solver/solver.dart';

/// Solves a live board for Hint and Hammer: bounded, on a background
/// isolate, never on the UI thread (GDD §9, D-039). Tests override it
/// with a synchronous solve.
typedef BoosterSolve = Future<SolveResult> Function(CircuitPuzzle puzzle);

final boosterSolverProvider = Provider<BoosterSolve>(
  (ref) =>
      (puzzle) => CircuitSolver.solveInBackground(
        puzzle,
        limits: BoosterPlanner.interactiveLimits,
      ),
);
