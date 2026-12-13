import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/generation/seeded_random.dart';
import 'package:snap_circuit/game/solver/solver.dart';

/// Hint advice: turn the tile at [position] clockwise [turns] times
/// (GDD §12: never misleading, never rotates by itself).
final class HintAdvice {
  const HintAdvice({required this.position, required this.turns});

  final GridPosition position;

  /// 1–3 clockwise taps.
  final int turns;

  @override
  bool operator ==(Object other) =>
      other is HintAdvice && other.position == position && other.turns == turns;

  @override
  int get hashCode => Object.hash(position, turns);

  @override
  String toString() => 'HintAdvice($position, $turns)';
}

/// A verified Shuffle result: [board] is not solved, differs from the
/// board it replaces, and reaches a solution in [cost] taps.
final class ShufflePlan {
  const ShufflePlan({required this.board, required this.cost});

  final Board board;
  final int cost;
}

/// Pure booster planning over a live board (GDD §12). Everything here is
/// deterministic and verified with [CircuitAnalyzer] or [WitnessPlanner];
/// nothing trusts a stored or computed board without checking it.
abstract final class BoosterPlanner {
  /// Search budget for interactive Hint and Hammer solving. The search
  /// runs on a background isolate; when it stops without a solution the
  /// stored witness is used instead (D-039, D-047). Running out of budget
  /// is never reported as "unsolvable".
  static const SolverLimits interactiveLimits = SolverLimits(maxNodes: 40000);

  /// Attempts at drawing a Shuffle configuration before giving up.
  static const int shuffleAttempts = 48;

  /// The solution to steer toward from [puzzle]'s current board: the
  /// solver's (closest known) solution when it found one, otherwise the
  /// level [witness] if it still solves the live board. Null when neither
  /// applies; boosters then refuse without charging.
  static Board? targetFor(
    CircuitPuzzle puzzle, {
    required Board witness,
    SolveResult? solved,
  }) {
    final found = solved?.solution;
    if (found != null && _solves(puzzle, found)) return found;
    return switch (WitnessPlanner.plan(puzzle, witness, movesLeft: 1 << 30)) {
      PlanReady() => witness,
      _ => null,
    };
  }

  /// Tiles that are wrong for [target] and what Hammer turns them into:
  /// unlocked, meaningfully rotatable, and with different ports.
  static Map<GridPosition, Tile> hammerTargets(Board current, Board target) {
    final out = <GridPosition, Tile>{};
    if (!_sameShape(current, target)) return out;
    for (final p in current.positions) {
      final now = current.tileAt(p);
      final want = target.tileAt(p);
      if (!now.rotatesMeaningfully || now.ports == want.ports) continue;
      final turns = now.turnsToReach(want.ports);
      if (turns == null || turns == 0) continue;
      var tile = now;
      for (var i = 0; i < turns; i++) {
        tile = tile.rotatedClockwise();
      }
      out[p] = tile;
    }
    return out;
  }

  /// One tile to turn toward [target]. Prefers a wrong tile next to a
  /// powered cell (where the player's circuit stops), then reading order.
  static HintAdvice? hint(CircuitPuzzle puzzle, Board target) {
    final targets = hammerTargets(puzzle.board, target);
    if (targets.isEmpty) return null;
    final analysis = CircuitAnalyzer.analyze(puzzle);
    GridPosition? best;
    for (final p in targets.keys) {
      final touchesPower = Direction.values.any((d) {
        final n = p.step(d);
        return puzzle.board.contains(n) && analysis.isPowered(n);
      });
      if (touchesPower || analysis.isPowered(p)) {
        best = p;
        break;
      }
      best ??= p;
    }
    final p = best;
    if (p == null) return null;
    final turns = puzzle.board.tileAt(p).turnsToReach(target.tileAt(p).ports);
    if (turns == null || turns == 0) return null;
    return HintAdvice(position: p, turns: turns);
  }

  /// A new, unsolved configuration reachable from [solution] in at most
  /// [movesLeft] taps (GDD §12 Shuffle). Re-orients only unlocked,
  /// meaningfully rotatable tiles, so types, locks and terminals stay.
  /// Aims at the difficulty of the current board ([targetCost], capped
  /// by [movesLeft]). Returns null when no candidate qualifies.
  static ShufflePlan? shuffle(
    CircuitPuzzle puzzle, {
    required Board solution,
    required int movesLeft,
    required int seed,
  }) {
    if (movesLeft < 1 || !_solves(puzzle, solution)) return null;
    final current = puzzle.board;
    final eligible = [
      for (final p in current.positions)
        if (current.tileAt(p).rotatesMeaningfully) p,
    ];
    if (eligible.isEmpty) return null;
    final distance = switch (WitnessPlanner.plan(
      puzzle,
      solution,
      movesLeft: 1 << 30,
    )) {
      PlanReady(:final moves) => moves,
      _ => movesLeft,
    };
    final targetCost = distance.clamp(1, movesLeft);
    final rng = SeededRandom(seed);
    for (var attempt = 0; attempt < shuffleAttempts; attempt++) {
      final candidate = _draw(solution, eligible, targetCost, rng);
      if (candidate == null || candidate == current) continue;
      final next = puzzle.withBoard(candidate);
      if (CircuitAnalyzer.analyze(next).isSolved) continue;
      // The proof: the solution is reachable from the candidate in budget.
      if (WitnessPlanner.plan(next, solution, movesLeft: movesLeft)
          case PlanReady(:final moves) when moves >= 1) {
        return ShufflePlan(board: candidate, cost: moves);
      }
    }
    return null;
  }

  static Board? _draw(
    Board solution,
    List<GridPosition> eligible,
    int targetCost,
    SeededRandom rng,
  ) {
    var board = solution;
    var cost = 0;
    for (final p in rng.shuffled(eligible)) {
      if (cost >= targetCost) break;
      final tile = solution.tileAt(p);
      final turns = 1 + rng.nextInt(tile.type.period - 1);
      var moved = tile;
      for (var i = 0; i < turns; i++) {
        moved = moved.rotatedClockwise();
      }
      if (moved.ports == tile.ports) continue;
      final back = moved.turnsToReach(tile.ports) ?? 0;
      if (back == 0 || cost + back > targetCost) continue;
      board = board.withTile(p, moved);
      cost += back;
    }
    return cost == 0 ? null : board;
  }

  static bool _solves(CircuitPuzzle puzzle, Board board) =>
      _sameShape(puzzle.board, board) &&
      _sameTiles(puzzle.board, board) &&
      CircuitAnalyzer.analyze(puzzle.withBoard(board)).isSolved;

  static bool _sameShape(Board a, Board b) =>
      a.rows == b.rows && a.cols == b.cols;

  static bool _sameTiles(Board a, Board b) {
    for (final p in a.positions) {
      final x = a.tileAt(p);
      final y = b.tileAt(p);
      if (x.type != y.type || x.locked != y.locked) return false;
      if (x.locked && x.ports != y.ports) return false;
    }
    return true;
  }
}
