import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/boosters/booster_inventory.dart';
import 'package:snap_circuit/game/boosters/booster_planner.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/solver/solver.dart';

void main() {
  final campaign = Campaign.parse(
    File('assets/levels/campaign_v1.json').readAsStringSync(),
  );

  Board turned(Board board, GridPosition p, int turns) {
    var tile = board.tileAt(p);
    for (var i = 0; i < turns; i++) {
      tile = tile.rotatedClockwise();
    }
    return board.withTile(p, tile);
  }

  group('BoosterInventory', () {
    test('adds, takes, caps and never goes below zero', () {
      final inv = BoosterInventory.empty.add(BoosterType.hint, 2);
      expect(inv.count(BoosterType.hint), 2);
      final once = inv.take(BoosterType.hint);
      expect(once?.count(BoosterType.hint), 1);
      expect(BoosterInventory.empty.take(BoosterType.hammer), isNull);
      expect(
        inv.add(BoosterType.hint, 500).count(BoosterType.hint),
        BoosterInventory.maxPerType,
      );
      expect(() => inv.add(BoosterType.hint, 0), throwsArgumentError);
      expect(
        () => BoosterInventory({BoosterType.undo: -1}),
        throwsArgumentError,
      );
    });

    test('round-trips through JSON and rejects bad data', () {
      final inv = BoosterInventory({
        BoosterType.hammer: 1,
        BoosterType.freeTurn: 3,
      });
      expect(BoosterInventory.fromJson(inv.toJson()), inv);
      expect(
        () => BoosterInventory.fromJson({'laser': 1}),
        throwsFormatException,
      );
      expect(
        () => BoosterInventory.fromJson({'hint': 'x'}),
        throwsFormatException,
      );
    });
  });

  group('targetFor', () {
    test('uses a verified solver solution, else the witness', () {
      final level = campaign.byNumber(30)!;
      final solved = CircuitSolver.solve(level.puzzle);
      expect(
        BoosterPlanner.targetFor(
          level.puzzle,
          witness: level.solution.board,
          solved: solved,
        ),
        solved.solution,
      );
      const unknown = SolveResult(
        status: SolveStatus.unknown,
        nodesExplored: 9,
      );
      expect(
        BoosterPlanner.targetFor(
          level.puzzle,
          witness: level.solution.board,
          solved: unknown,
        ),
        level.solution.board,
        reason: 'an exhausted budget falls back, never claims unsolvable',
      );
    });

    test('refuses a board that does not solve the live puzzle', () {
      final a = campaign.byNumber(30)!;
      final b = campaign.byNumber(31)!;
      expect(
        BoosterPlanner.targetFor(a.puzzle, witness: a.puzzle.board),
        isNull,
      );
      expect(
        BoosterPlanner.targetFor(a.puzzle, witness: b.solution.board),
        isNull,
      );
    });
  });

  test('every level: hint and hammer targets steer to a real solution', () {
    for (final level in campaign.levels) {
      final puzzle = level.puzzle;
      final target = level.solution.board;
      final targets = BoosterPlanner.hammerTargets(puzzle.board, target);
      expect(targets, isNotEmpty, reason: 'level ${level.number}');
      var board = puzzle.board;
      for (final MapEntry(key: p, value: tile) in targets.entries) {
        final now = puzzle.board.tileAt(p);
        expect(now.locked, isFalse);
        expect(tile.type, now.type);
        expect(tile.ports, target.tileAt(p).ports);
        board = board.withTile(p, tile);
      }
      expect(
        CircuitAnalyzer.analyze(puzzle.withBoard(board)).isSolved,
        isTrue,
        reason: 'hammering every target solves level ${level.number}',
      );
      final hint = BoosterPlanner.hint(puzzle, target);
      expect(hint, isNotNull);
      expect(targets.containsKey(hint!.position), isTrue);
      expect(
        turned(
          puzzle.board,
          hint.position,
          hint.turns,
        ).tileAt(hint.position).ports,
        target.tileAt(hint.position).ports,
      );
    }
  });

  test('every level: shuffle is unsolved, structure-preserving and '
      'provably solvable within the moves left', () {
    var planned = 0;
    for (final level in campaign.levels) {
      final puzzle = level.puzzle;
      final plan = BoosterPlanner.shuffle(
        puzzle,
        solution: level.solution.board,
        movesLeft: level.moveBudget,
        seed: level.number,
      );
      if (plan == null) continue;
      planned++;
      final next = puzzle.withBoard(plan.board);
      expect(plan.board, isNot(puzzle.board));
      expect(CircuitAnalyzer.analyze(next).isSolved, isFalse);
      for (final p in puzzle.board.positions) {
        final a = puzzle.board.tileAt(p);
        final b = plan.board.tileAt(p);
        expect(b.type, a.type);
        expect(b.locked, a.locked);
        if (a.locked) expect(b.ports, a.ports);
      }
      expect(plan.cost, inInclusiveRange(1, level.moveBudget));
      expect(
        WitnessPlanner.plan(
          next,
          level.solution.board,
          movesLeft: level.moveBudget,
        ),
        isA<PlanReady>(),
      );
    }
    expect(planned, campaign.levels.length);
  });

  test('shuffle is deterministic per seed and refuses with no moves', () {
    final level = campaign.byNumber(95)!;
    ShufflePlan? run(int seed, int moves) => BoosterPlanner.shuffle(
      level.puzzle,
      solution: level.solution.board,
      movesLeft: moves,
      seed: seed,
    );
    expect(run(7, 20)?.board, run(7, 20)?.board);
    expect(run(7, 20)?.board, isNot(run(8, 20)?.board));
    expect(run(7, 0), isNull);
    expect(run(7, 1)?.cost, anyOf(isNull, 1));
  });
}
