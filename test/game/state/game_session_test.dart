import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/levels/star_thresholds.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/game/state/history_entry.dart';
import 'package:snap_circuit/game/state/session_phase.dart';
import 'package:snap_circuit/game/state/session_rejection.dart';

import '../circuit/circuit_fixtures.dart';

void main() {
  const left = GridPosition(0, 0);
  const middle = GridPosition(0, 1);
  const locked = GridPosition(0, 3);
  const cross = GridPosition(0, 4);

  /// One straight (0,1) must turn once; (0,0) is a decoy-free straight.
  GameSession start({int budget = 3}) => GameSession.start(
    levelId: 'c001',
    attemptId: 'a1',
    puzzle: puzzle(
      'S1 S0 S1 S1L X0',
      sources: [source('s', 0, 0, Direction.west)],
      receivers: [receiver('r', 0, 4, Direction.east)],
    ),
    moveBudget: budget,
    stars: const StarThresholds(three: 1, two: 2),
  );

  GameSession accept(SessionResult result) => switch (result) {
    SessionAccepted(:final session) => session,
    SessionRejected(:final reason) => fail('rejected: $reason'),
  };

  SessionRejection reject(SessionResult result) => switch (result) {
    SessionRejected(:final reason) => reason,
    SessionAccepted() => fail('unexpectedly accepted'),
  };

  test('starts playing with the full budget and no history', () {
    final s = start();
    expect(s.phase, isA<Playing>());
    expect(s.movesLeft, 3);
    expect(s.history, isEmpty);
    expect(s.meaningfulAction, isFalse);
    expect(s.canUndo, isFalse);
    expect(s.analysis.isSolved, isFalse);
    expect(
      () => GameSession.start(
        levelId: 'x',
        attemptId: 'a',
        puzzle: s.puzzle,
        moveBudget: 0,
        stars: s.stars,
      ),
      throwsArgumentError,
    );
  });

  test('a winning tap on the final move wins, not out of moves', () {
    final s = accept(start(budget: 1).rotate(middle));
    expect(s.phase, isA<Won>());
    expect((s.phase as Won).stars, 3);
    expect(s.movesLeft, 0);
    expect(s.phase.isTerminal, isTrue);
  });

  test('stars follow the moves used', () {
    var s = accept(start(budget: 5).rotate(left));
    s = accept(s.rotate(left));
    s = accept(s.rotate(middle));
    expect((s.phase as Won).stars, 1);
  });

  test('a wasted last move runs out of moves', () {
    final s = accept(start(budget: 1).rotate(left));
    expect(s.phase, isA<OutOfMoves>());
    expect(reject(s.rotate(middle)), SessionRejection.wrongPhase);
  });

  test('refused taps cost nothing and change nothing', () {
    final s = start();
    expect(reject(s.rotate(locked)), SessionRejection.tileLocked);
    expect(reject(s.rotate(cross)), SessionRejection.tileFixed);
    expect(
      reject(s.rotate(const GridPosition(2, 0))),
      SessionRejection.outsideBoard,
    );
    expect(s.movesUsed, 0);
    expect(s.meaningfulAction, isFalse);
  });

  group('undo', () {
    test('restores the tile and refunds the move', () {
      final played = accept(start().rotate(left));
      final undone = accept(played.undo());
      expect(undone.puzzle, start().puzzle);
      expect(undone.movesUsed, 0);
      expect(undone.undosUsed, 1);
      expect(undone.history, isEmpty);
      expect(undone.meaningfulAction, isTrue);
    });

    test('recovers from out of moves', () {
      final out = accept(start(budget: 1).rotate(left));
      final back = accept(out.undo());
      expect(back.phase, isA<Playing>());
      expect(back.movesLeft, 1);
      expect(accept(back.rotate(middle)).phase, isA<Won>());
    });

    test('is refused with no history, after a win or across a barrier', () {
      expect(reject(start().undo()), SessionRejection.nothingToUndo);
      final won = accept(start().rotate(middle));
      expect(reject(won.undo()), SessionRejection.wrongPhase);
      final barred = GameSession.restore(
        levelId: 'c001',
        attemptId: 'a1',
        puzzle: start().puzzle,
        moveBudget: 3,
        stars: start().stars,
        movesUsed: 1,
        phase: const Playing(),
        meaningfulAction: true,
        freeTurnArmed: false,
        undosUsed: 0,
        history: [
          ManualRotation(
            position: left,
            previous: Tile(TileType.straight),
            charged: true,
          ),
          const HistoryBarrier(),
        ],
      );
      expect(barred.canUndo, isFalse);
      expect(reject(barred.undo()), SessionRejection.nothingToUndo);
    });
  });

  group('free turn', () {
    test('the next rotation costs no move and is not refunded', () {
      final armed = accept(start().armFreeTurn());
      expect(reject(armed.armFreeTurn()), SessionRejection.wrongPhase);
      final turned = accept(armed.rotate(left));
      expect(turned.movesUsed, 0);
      expect(turned.freeTurnArmed, isFalse);
      final undone = accept(turned.undo());
      expect(undone.movesUsed, 0);
    });

    test('a refused tap does not consume it', () {
      final armed = accept(start().armFreeTurn());
      expect(reject(armed.rotate(locked)), SessionRejection.tileLocked);
      expect(armed.freeTurnArmed, isTrue);
    });

    test('recovers from out of moves for one rotation', () {
      final out = accept(start(budget: 1).rotate(left));
      final armed = accept(out.armFreeTurn());
      expect(armed.phase, isA<Playing>());
      final again = accept(armed.rotate(left));
      expect(again.phase, isA<OutOfMoves>());
      // Two wasted taps exhaust a budget of 2; a free turn then wins.
      final exhausted = accept(
        accept(start(budget: 2).rotate(left)).rotate(left),
      );
      expect(exhausted.phase, isA<OutOfMoves>());
      final win = accept(accept(exhausted.armFreeTurn()).rotate(middle));
      expect(win.phase, isA<Won>());
      expect(win.movesUsed, 2);
      expect((win.phase as Won).stars, 2);
    });

    test('can be cancelled', () {
      final armed = accept(start().armFreeTurn());
      expect(accept(armed.disarmFreeTurn()).freeTurnArmed, isFalse);
      expect(reject(start().disarmFreeTurn()), SessionRejection.wrongPhase);
      final out = accept(start(budget: 1).rotate(left));
      final cancelled = accept(accept(out.armFreeTurn()).disarmFreeTurn());
      expect(cancelled.phase, isA<OutOfMoves>());
    });
  });

  group('pause, recovery and leaving', () {
    test('pause blocks play until resumed', () {
      final paused = accept(start().pause());
      expect(reject(paused.rotate(middle)), SessionRejection.wrongPhase);
      expect(reject(paused.pause()), SessionRejection.wrongPhase);
      expect(accept(paused.resume()).phase, isA<Playing>());
      expect(reject(start().resume()), SessionRejection.wrongPhase);
    });

    test('extra moves continue the same attempt', () {
      final out = accept(start(budget: 1).rotate(left));
      expect(reject(out.grantMoves(0)), SessionRejection.invalidAmount);
      expect(reject(start().grantMoves(5)), SessionRejection.wrongPhase);
      final more = accept(out.grantMoves(5));
      expect(more.phase, isA<Playing>());
      expect(more.movesLeft, 5);
      expect(more.attemptId, out.attemptId);
    });

    test('finalising an out-of-moves attempt fails it', () {
      final out = accept(start(budget: 1).rotate(left));
      expect(accept(out.finalizeFailure()).phase, isA<Failed>());
      expect(reject(start().finalizeFailure()), SessionRejection.wrongPhase);
    });

    test('leaving costs a life only after meaningful play', () {
      expect(accept(start().leave()).phase, isA<Abandoned>());
      expect(accept(accept(start().pause()).leave()).phase, isA<Abandoned>());
      final played = accept(start().rotate(left));
      expect(accept(played.leave()).phase, isA<Failed>());
      final undone = accept(played.undo());
      expect(accept(undone.leave()).phase, isA<Failed>());
      final won = accept(start().rotate(middle));
      expect(reject(won.leave()), SessionRejection.wrongPhase);
    });
  });

  test('restore rejects inconsistent values', () {
    GameSession restore({
      int used = 0,
      int undos = 0,
      List<HistoryEntry> history = const [],
    }) => GameSession.restore(
      levelId: 'c001',
      attemptId: 'a1',
      puzzle: start().puzzle,
      moveBudget: 3,
      stars: start().stars,
      movesUsed: used,
      phase: const Playing(),
      meaningfulAction: false,
      freeTurnArmed: false,
      undosUsed: undos,
      history: history,
    );
    expect(restore().movesLeft, 3);
    expect(() => restore(used: 4), throwsArgumentError);
    expect(() => restore(used: -1), throwsArgumentError);
    expect(() => restore(undos: -1), throwsArgumentError);
    expect(
      () => restore(
        history: [
          ManualRotation(
            position: const GridPosition(5, 5),
            previous: Tile(TileType.straight),
            charged: true,
          ),
        ],
      ),
      throwsArgumentError,
    );
  });

  test('phase codes are stable', () {
    expect(
      [
        const Playing(),
        const Paused(),
        const OutOfMoves(),
        const Won(2),
        const Failed(),
        const Abandoned(),
      ].map((p) => p.code),
      ['playing', 'paused', 'outOfMoves', 'won', 'failed', 'abandoned'],
    );
    expect(const HistoryBarrier(), const HistoryBarrier());
    expect(const HistoryBarrier().hashCode, const HistoryBarrier().hashCode);
    final rotation = ManualRotation(
      position: left,
      previous: Tile(TileType.corner),
      charged: false,
    );
    expect(
      rotation,
      ManualRotation(
        position: left,
        previous: Tile(TileType.corner),
        charged: false,
      ),
    );
    expect(
      rotation.hashCode,
      ManualRotation(
        position: left,
        previous: Tile(TileType.corner),
        charged: false,
      ).hashCode,
    );
  });
}
