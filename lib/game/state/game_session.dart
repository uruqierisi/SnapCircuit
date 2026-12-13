import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/levels/star_thresholds.dart';
import 'package:snap_circuit/game/state/history_entry.dart';
import 'package:snap_circuit/game/state/session_phase.dart';
import 'package:snap_circuit/game/state/session_rejection.dart';

/// Result of a session command: a new session, or a refusal that leaves
/// the session untouched (TDD §4: no exceptions, no silent mutation).
sealed class SessionResult {
  const SessionResult();
}

final class SessionAccepted extends SessionResult {
  const SessionAccepted(this.session);
  final GameSession session;
}

final class SessionRejected extends SessionResult {
  const SessionRejected(this.reason);
  final SessionRejection reason;
}

/// One attempt at one level: immutable, every command returns a new value
/// (GDD §5 rotation rules, §8 failure rules, TDD §4).
final class GameSession {
  GameSession._({
    required this.levelId,
    required this.attemptId,
    required this.puzzle,
    required this.moveBudget,
    required this.stars,
    required this.movesUsed,
    required this.phase,
    required this.meaningfulAction,
    required this.freeTurnArmed,
    required this.undosUsed,
    required this.shufflesUsed,
    required this.boostersUsed,
    required List<HistoryEntry> history,
  }) : history = List.unmodifiable(history);

  /// A fresh attempt at [puzzle] (the level's start state).
  factory GameSession.start({
    required String levelId,
    required String attemptId,
    required CircuitPuzzle puzzle,
    required int moveBudget,
    required StarThresholds stars,
  }) {
    if (moveBudget < 1) throw ArgumentError.value(moveBudget, 'moveBudget');
    return GameSession._(
      levelId: levelId,
      attemptId: attemptId,
      puzzle: puzzle,
      moveBudget: moveBudget,
      stars: stars,
      movesUsed: 0,
      phase: const Playing(),
      meaningfulAction: false,
      freeTurnArmed: false,
      undosUsed: 0,
      shufflesUsed: 0,
      boostersUsed: 0,
      history: const [],
    );
  }

  /// Rebuilds a persisted session. Throws an [ArgumentError] when the
  /// values are inconsistent (callers then discard the saved attempt).
  factory GameSession.restore({
    required String levelId,
    required String attemptId,
    required CircuitPuzzle puzzle,
    required int moveBudget,
    required StarThresholds stars,
    required int movesUsed,
    required SessionPhase phase,
    required bool meaningfulAction,
    required bool freeTurnArmed,
    required int undosUsed,
    required List<HistoryEntry> history,
    int shufflesUsed = 0,
    int boostersUsed = 0,
  }) {
    if (moveBudget < 1 || movesUsed < 0 || movesUsed > moveBudget) {
      throw ArgumentError('moves $movesUsed of $moveBudget');
    }
    if (undosUsed < 0) throw ArgumentError.value(undosUsed, 'undosUsed');
    if (shufflesUsed < 0 || boostersUsed < 0) {
      throw ArgumentError('booster counters $shufflesUsed/$boostersUsed');
    }
    for (final entry in history) {
      if (entry is ManualRotation && !puzzle.board.contains(entry.position)) {
        throw ArgumentError('history outside the board');
      }
    }
    return GameSession._(
      levelId: levelId,
      attemptId: attemptId,
      puzzle: puzzle,
      moveBudget: moveBudget,
      stars: stars,
      movesUsed: movesUsed,
      phase: phase,
      meaningfulAction: meaningfulAction,
      freeTurnArmed: freeTurnArmed,
      undosUsed: undosUsed,
      shufflesUsed: shufflesUsed,
      boostersUsed: boostersUsed,
      history: history,
    );
  }

  final String levelId;

  /// Unique per attempt; async results and transactions carry it so stale
  /// ones are dropped and rewards apply once.
  final String attemptId;

  /// The current board with the level's terminals.
  final CircuitPuzzle puzzle;

  /// Normal moves available in total (level budget plus recovery grants).
  final int moveBudget;
  final StarThresholds stars;

  /// Normal moves spent (Free Turn rotations are not counted).
  final int movesUsed;
  final SessionPhase phase;

  /// True after the first accepted rotation: leaving then costs a life.
  final bool meaningfulAction;

  /// The next valid rotation costs no move (Free Turn, GDD §12).
  final bool freeTurnArmed;

  /// Undos performed this attempt (free allowance is an economy rule).
  final int undosUsed;

  /// Shuffles performed this attempt (free allowance is an economy rule).
  final int shufflesUsed;

  /// Booster applications this attempt (any type). Gives every booster
  /// payment a unique, deterministic transaction id.
  final int boostersUsed;

  /// Undo history, oldest first.
  final List<HistoryEntry> history;

  int get movesLeft => moveBudget - movesUsed;

  CircuitAnalysis get analysis => CircuitAnalyzer.analyze(puzzle);

  /// Whether [undo] would be accepted now.
  bool get canUndo =>
      (phase is Playing || phase is OutOfMoves) &&
      history.isNotEmpty &&
      history.last is ManualRotation;

  /// Taps [position] (GDD §5): checks phase, tile and moves, rotates,
  /// records history, charges the move, then evaluates win before
  /// out-of-moves.
  SessionResult rotate(GridPosition position) {
    if (phase is! Playing) {
      return const SessionRejected(SessionRejection.wrongPhase);
    }
    if (!puzzle.board.contains(position)) {
      return const SessionRejected(SessionRejection.outsideBoard);
    }
    final free = freeTurnArmed;
    if (!free && movesLeft <= 0) {
      return const SessionRejected(SessionRejection.noMovesLeft);
    }
    final previous = puzzle.board.tileAt(position);
    final Board board;
    switch (puzzle.board.rotate(position)) {
      case Rotated(board: final rotated):
        board = rotated;
      case RotationBlockedLocked():
        return const SessionRejected(SessionRejection.tileLocked);
      case RotationWithoutEffect():
        return const SessionRejected(SessionRejection.tileFixed);
    }
    final next = puzzle.withBoard(board);
    final used = movesUsed + (free ? 0 : 1);
    return SessionAccepted(
      _copy(
        puzzle: next,
        movesUsed: used,
        meaningfulAction: true,
        freeTurnArmed: false,
        history: [
          ...history,
          ManualRotation(
            position: position,
            previous: previous,
            charged: !free,
          ),
        ],
        phase: _phaseAfterMove(next, used),
      ),
    );
  }

  /// Reverts the latest manual rotation and refunds its move (GDD §12).
  /// Allowed while playing or out of moves; never after a win or across a
  /// booster barrier.
  SessionResult undo() {
    if (phase is! Playing && phase is! OutOfMoves) {
      return const SessionRejected(SessionRejection.wrongPhase);
    }
    final last = history.isEmpty ? null : history.last;
    if (last is! ManualRotation) {
      return const SessionRejected(SessionRejection.nothingToUndo);
    }
    final board = puzzle.board.withTile(last.position, last.previous);
    return SessionAccepted(
      _copy(
        puzzle: puzzle.withBoard(board),
        movesUsed: movesUsed - (last.charged ? 1 : 0),
        history: history.sublist(0, history.length - 1),
        undosUsed: undosUsed + 1,
        phase: const Playing(),
      ),
    );
  }

  SessionResult pause() => phase is Playing
      ? SessionAccepted(_copy(phase: const Paused()))
      : const SessionRejected(SessionRejection.wrongPhase);

  SessionResult resume() => phase is Paused
      ? SessionAccepted(_copy(phase: const Playing()))
      : const SessionRejected(SessionRejection.wrongPhase);

  /// Recovery: [count] more moves continue the same attempt (GDD §8).
  SessionResult grantMoves(int count) {
    if (count <= 0) {
      return const SessionRejected(SessionRejection.invalidAmount);
    }
    if (phase is! OutOfMoves) {
      return const SessionRejected(SessionRejection.wrongPhase);
    }
    return SessionAccepted(
      _copy(moveBudget: moveBudget + count, phase: const Playing()),
    );
  }

  /// Arms a Free Turn: the next valid rotation costs no move (GDD §12).
  /// Also a recovery from out of moves. Paying for it is an economy rule.
  SessionResult armFreeTurn() {
    if (freeTurnArmed || (phase is! Playing && phase is! OutOfMoves)) {
      return const SessionRejected(SessionRejection.wrongPhase);
    }
    return SessionAccepted(_copy(freeTurnArmed: true, phase: const Playing()));
  }

  /// Cancels an armed Free Turn (never consumed by a refused tap).
  SessionResult disarmFreeTurn() {
    if (!freeTurnArmed || phase is! Playing) {
      return const SessionRejected(SessionRejection.wrongPhase);
    }
    return SessionAccepted(
      _copy(
        freeTurnArmed: false,
        phase: movesLeft <= 0 ? const OutOfMoves() : const Playing(),
      ),
    );
  }

  /// Hammer (GDD §12): snaps the unlocked tile at [position] to [target]
  /// (same type, different ports). No move cost; a history barrier. The
  /// caller proves [target] belongs to a solution of the current board.
  SessionResult hammer(GridPosition position, Tile target) {
    if (phase is! Playing) {
      return const SessionRejected(SessionRejection.wrongPhase);
    }
    if (!puzzle.board.contains(position)) {
      return const SessionRejected(SessionRejection.outsideBoard);
    }
    final now = puzzle.board.tileAt(position);
    if (now.locked) return const SessionRejected(SessionRejection.tileLocked);
    if (!now.rotatesMeaningfully ||
        target.type != now.type ||
        target.locked ||
        target.ports == now.ports) {
      return const SessionRejected(SessionRejection.tileFixed);
    }
    final next = puzzle.withBoard(puzzle.board.withTile(position, target));
    final solved = CircuitAnalyzer.analyze(next).isSolved;
    return SessionAccepted(
      _copy(
        puzzle: next,
        meaningfulAction: true,
        boostersUsed: boostersUsed + 1,
        history: [...history, const HistoryBarrier()],
        phase: solved ? Won(stars.starsFor(movesUsed)) : phase,
      ),
    );
  }

  /// Shuffle (GDD §12): replaces the board with [board], which must keep
  /// every tile type and lock, differ from the current board and not be
  /// solved. Moves are unchanged; history is cleared behind a barrier.
  SessionResult shuffle(Board board) {
    if (phase is! Playing) {
      return const SessionRejected(SessionRejection.wrongPhase);
    }
    final current = puzzle.board;
    if (board.rows != current.rows || board.cols != current.cols) {
      return const SessionRejected(SessionRejection.invalidBoard);
    }
    for (final p in current.positions) {
      final a = current.tileAt(p);
      final b = board.tileAt(p);
      if (a.type != b.type || a.locked != b.locked) {
        return const SessionRejected(SessionRejection.invalidBoard);
      }
      if (a.locked && a.ports != b.ports) {
        return const SessionRejected(SessionRejection.invalidBoard);
      }
    }
    final next = puzzle.withBoard(board);
    if (board == current || CircuitAnalyzer.analyze(next).isSolved) {
      return const SessionRejected(SessionRejection.invalidBoard);
    }
    return SessionAccepted(
      _copy(
        puzzle: next,
        meaningfulAction: true,
        shufflesUsed: shufflesUsed + 1,
        boostersUsed: boostersUsed + 1,
        history: const [HistoryBarrier()],
      ),
    );
  }

  /// Counts a booster use that did not change the board through [hammer]
  /// or [shuffle] (Hint, a consumed Free Turn), for unique payment ids.
  GameSession countBoosterUse() => _copy(boostersUsed: boostersUsed + 1);

  /// The player gives up on an out-of-moves attempt: it fails.
  SessionResult finalizeFailure() => phase is OutOfMoves
      ? SessionAccepted(_copy(phase: const Failed()))
      : const SessionRejected(SessionRejection.wrongPhase);

  /// The player leaves the level. After meaningful play this is a failure
  /// (one life); before it, it costs nothing (GDD §8).
  SessionResult leave() {
    if (phase.isTerminal) {
      return const SessionRejected(SessionRejection.wrongPhase);
    }
    return SessionAccepted(
      _copy(phase: meaningfulAction ? const Failed() : const Abandoned()),
    );
  }

  SessionPhase _phaseAfterMove(CircuitPuzzle next, int used) {
    if (CircuitAnalyzer.analyze(next).isSolved) {
      return Won(stars.starsFor(used));
    }
    // Also after a Free Turn rotation made with no normal moves left.
    return used >= moveBudget ? const OutOfMoves() : const Playing();
  }

  GameSession _copy({
    CircuitPuzzle? puzzle,
    int? moveBudget,
    int? movesUsed,
    SessionPhase? phase,
    bool? meaningfulAction,
    bool? freeTurnArmed,
    int? undosUsed,
    int? shufflesUsed,
    int? boostersUsed,
    List<HistoryEntry>? history,
  }) => GameSession._(
    levelId: levelId,
    attemptId: attemptId,
    puzzle: puzzle ?? this.puzzle,
    moveBudget: moveBudget ?? this.moveBudget,
    stars: stars,
    movesUsed: movesUsed ?? this.movesUsed,
    phase: phase ?? this.phase,
    meaningfulAction: meaningfulAction ?? this.meaningfulAction,
    freeTurnArmed: freeTurnArmed ?? this.freeTurnArmed,
    undosUsed: undosUsed ?? this.undosUsed,
    shufflesUsed: shufflesUsed ?? this.shufflesUsed,
    boostersUsed: boostersUsed ?? this.boostersUsed,
    history: history ?? this.history,
  );
}
