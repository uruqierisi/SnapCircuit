import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/solver/solver.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

void main() {
  final campaign = Campaign.parse(
    File(CampaignLoader.assetPath).readAsStringSync(),
  );

  int budgetOf(int n) => campaign.byNumber(n)!.moveBudget;

  test('every level witness is a valid plan from its start', () {
    for (final level in campaign.levels) {
      final plan = WitnessPlanner.plan(
        level.puzzle,
        level.solution.board,
        movesLeft: level.moveBudget,
      );
      expect(plan, isA<PlanReady>(), reason: level.id);
    }
  });

  test('following the plan solves the board', () {
    final level = campaign.byNumber(20)!;
    final plan = WitnessPlanner.plan(
      level.puzzle,
      level.solution.board,
      movesLeft: level.moveBudget,
    ) as PlanReady;
    var board = level.puzzle.board;
    for (final p in plan.taps) {
      board = (board.rotate(p) as Rotated).board;
    }
    expect(
      CircuitAnalyzer.analyze(level.puzzle.withBoard(board)).isSolved,
      isTrue,
    );
    expect(plan.moves, plan.taps.length);
  });

  test('too few moves left is over budget, never "unsolvable"', () {
    final level = campaign.byNumber(20)!;
    final ready = WitnessPlanner.plan(
      level.puzzle,
      level.solution.board,
      movesLeft: 99,
    ) as PlanReady;
    final plan = WitnessPlanner.plan(
      level.puzzle,
      level.solution.board,
      movesLeft: ready.moves - 1,
    );
    expect(plan, isA<PlanOverBudget>());
    plan as PlanOverBudget;
    expect(plan.needed, ready.moves);
    expect(plan.movesLeft, ready.moves - 1);
    expect(budgetOf(20), greaterThanOrEqualTo(ready.moves));
  });

  test('a witness that turns a locked tile is refused', () {
    final level = campaign.byNumber(16)!;
    final board = level.puzzle.board;
    final locked = board.positions.firstWhere((p) {
      final t = board.tileAt(p);
      return t.locked && t.type.period > 1;
    });
    final t = board.tileAt(locked);
    final witness = level.solution.board.withTile(
      locked,
      t.copyWith(orientation: (t.orientation + 1) % 4),
    );
    final plan = WitnessPlanner.plan(level.puzzle, witness, movesLeft: 99);
    expect(plan, isA<PlanLockedMismatch>());
    expect((plan as PlanLockedMismatch).position, locked);
  });

  test('a witness for another board is a shape mismatch', () {
    final plan = WitnessPlanner.plan(
      campaign.byNumber(1)!.puzzle,
      campaign.byNumber(100)!.solution.board,
      movesLeft: 99,
    );
    expect(plan, isA<PlanShapeMismatch>());
  });

  test('a stale witness that no longer solves is refused', () {
    // Level 1's own start board as a "witness": every tile reachable
    // (zero taps), but it does not solve the puzzle.
    final level = campaign.byNumber(1)!;
    final plan = WitnessPlanner.plan(
      level.puzzle,
      level.puzzle.board,
      movesLeft: 99,
    );
    expect(plan, isA<PlanDoesNotSolve>());
  });
}
