import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/gameplay/tutorial_focus.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/solver/solver.dart';

import '../../game/board/board_fixtures.dart';

void main() {
  GridPosition? focus(int n) {
    final s = sessionFor(n);
    return TutorialFocus.cellFor(level(n), s.puzzle, movesLeft: s.movesLeft);
  }

  test('rotation lessons point at the first step of a valid plan', () {
    for (final n in [1, 2, 3, 8, 36]) {
      final s = sessionFor(n);
      final plan = WitnessPlanner.plan(
        s.puzzle,
        level(n).solution.board,
        movesLeft: s.movesLeft,
      );
      expect(plan, isA<PlanReady>(), reason: 'level $n');
      expect(focus(n), (plan as PlanReady).taps.first, reason: 'level $n');
      expect(s.puzzle.board.tileAt(focus(n)!).locked, isFalse);
    }
  });

  test('the locked-tiles lesson points at a locked tile', () {
    final cell = focus(16);
    expect(cell, isNotNull);
    expect(sessionFor(16).puzzle.board.tileAt(cell!).locked, isTrue);
  });

  test('lessons without a single step, and normal levels, show none', () {
    for (final n in [4, 5, 41, 6, 50, 100]) {
      expect(focus(n), isNull, reason: 'level $n');
    }
  });

  group('TutorialGuideTracker', () {
    test('guides once per attempt and clears after the first move', () {
      final tracker = TutorialGuideTracker();
      final shown = <GridPosition?>[];
      final s = sessionFor(1);
      tracker.update(s, level(1), shown.add);
      expect(shown, [focus(1)]);
      tracker.update(s, level(1), shown.add);
      expect(shown, hasLength(1), reason: 'same attempt, no move: unchanged');

      final moved = rotated(s, focus(1)!);
      tracker.update(moved, level(1), shown.add);
      expect(shown.last, isNull);
      expect(tracker.done, isTrue);

      tracker.update(sessionFor(1, attemptId: 'a2'), level(1), shown.add);
      expect(shown.last, focus(1));
      expect(tracker.done, isFalse);
    });

    test('a resumed attempt with moves played shows no guide', () {
      final tracker = TutorialGuideTracker();
      final shown = <GridPosition?>[];
      final moved = rotated(sessionFor(1), focus(1)!);
      tracker.update(moved, level(1), shown.add);
      expect(shown, [null]);
    });
  });
}
