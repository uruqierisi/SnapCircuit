import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/levels/levels.dart';
import 'package:snap_circuit/game/solver/solver.dart';
import 'package:snap_circuit/game/state/game_session.dart';

/// Which tile a tutorial level points at (GDD tutorial scope). Only the very
/// first step is ever shown, only on tutorial levels, and only before the
/// first move: the guide never reveals a solution beyond what the lesson
/// teaches.
abstract final class TutorialFocus {
  /// Lessons that point at the first tile to rotate.
  static const Set<String> _firstTap = {
    'rotate_straight',
    'rotate_corner',
    'complete_path',
    'branch_tee',
    'cross_junction',
  };

  /// The cell to highlight for [level] on [puzzle], or null.
  static GridPosition? cellFor(
    LevelDefinition level,
    CircuitPuzzle puzzle, {
    required int movesLeft,
  }) {
    final key = level.tutorial;
    if (key == null) return null;
    if (key == 'locked_tiles') {
      for (final p in puzzle.board.positions) {
        if (puzzle.board.tileAt(p).locked) return p;
      }
      return null;
    }
    if (!_firstTap.contains(key)) return null;
    final plan = WitnessPlanner.plan(
      puzzle,
      level.solution.board,
      movesLeft: movesLeft,
    );
    return switch (plan) {
      PlanReady(:final taps) when taps.isNotEmpty => taps.first,
      _ => null,
    };
  }
}

/// Tracks the tutorial guide per attempt: it is set up once when an attempt
/// opens and removed for good after the first move or a tap on the guided
/// tile.
final class TutorialGuideTracker {
  String? _attempt;
  bool _done = false;

  /// True once the player followed (or moved past) the guide.
  bool get done => _done;

  void markDone() => _done = true;

  /// Updates [guide] (the board's highlight) for [session].
  void update(
    GameSession session,
    LevelDefinition? level,
    void Function(GridPosition? cell) guide,
  ) {
    if (session.attemptId != _attempt) {
      _attempt = session.attemptId;
      _done = false;
      guide(
        level == null || session.movesUsed > 0
            ? null
            : TutorialFocus.cellFor(
                level,
                session.puzzle,
                movesLeft: session.movesLeft,
              ),
      );
    } else if (session.movesUsed > 0 && !_done) {
      guide(null);
      _done = true;
    }
  }
}
