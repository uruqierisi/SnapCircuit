import 'package:snap_circuit/game/circuit/circuit.dart';

/// Whether a stored solution (a level's witness board, or an earlier solver
/// result) is still an actionable recommendation for the live board.
///
/// A stored board describes *a* solved state, not a plan. Before a hint or
/// booster presents it, [WitnessPlanner.plan] revalidates it against the
/// current board: same shape and tiles, locked tiles already in place,
/// every target reachable by clockwise taps, the reached board actually
/// solving the puzzle, and the taps fitting the moves left.
sealed class WitnessPlan {
  const WitnessPlan();
}

/// The witness applies: tapping [taps] (in any order) solves the puzzle in
/// [moves] moves, within the budget.
final class PlanReady extends WitnessPlan {
  PlanReady(List<GridPosition> taps) : taps = List.unmodifiable(taps);

  final List<GridPosition> taps;

  int get moves => taps.length;
}

/// The witness is for a different board (size or tile types differ).
final class PlanShapeMismatch extends WitnessPlan {
  const PlanShapeMismatch();
}

/// A locked tile does not already match the witness; it can never turn.
final class PlanLockedMismatch extends WitnessPlan {
  const PlanLockedMismatch(this.position);

  final GridPosition position;
}

/// No number of taps gives the tile at [position] the witness ports.
final class PlanUnreachable extends WitnessPlan {
  const PlanUnreachable(this.position);

  final GridPosition position;
}

/// The reached board does not solve the puzzle (stale or wrong witness).
final class PlanDoesNotSolve extends WitnessPlan {
  const PlanDoesNotSolve();
}

/// The plan needs [needed] moves but only [movesLeft] remain.
final class PlanOverBudget extends WitnessPlan {
  const PlanOverBudget({required this.needed, required this.movesLeft});

  final int needed;
  final int movesLeft;
}

/// Revalidates stored solutions (see [WitnessPlan]). Pure and cheap:
/// one pass over the board plus one connectivity analysis.
abstract final class WitnessPlanner {
  /// Plans [puzzle]'s current board toward [witness] with [movesLeft]
  /// moves remaining.
  static WitnessPlan plan(
    CircuitPuzzle puzzle,
    Board witness, {
    required int movesLeft,
  }) {
    final board = puzzle.board;
    if (board.rows != witness.rows || board.cols != witness.cols) {
      return const PlanShapeMismatch();
    }
    final taps = <GridPosition>[];
    var reached = board;
    for (final p in board.positions) {
      final now = board.tileAt(p);
      final want = witness.tileAt(p);
      if (now.type != want.type) return const PlanShapeMismatch();
      final turns = now.turnsToReach(want.ports);
      if (turns == null) {
        return now.locked ? PlanLockedMismatch(p) : PlanUnreachable(p);
      }
      if (turns == 0) continue;
      var tile = now;
      for (var i = 0; i < turns; i++) {
        tile = tile.rotatedClockwise();
      }
      reached = reached.withTile(p, tile);
      taps.addAll(List.filled(turns, p));
    }
    if (!CircuitAnalyzer.analyze(puzzle.withBoard(reached)).isSolved) {
      return const PlanDoesNotSolve();
    }
    if (taps.length > movesLeft) {
      return PlanOverBudget(needed: taps.length, movesLeft: movesLeft);
    }
    return PlanReady(taps);
  }
}
