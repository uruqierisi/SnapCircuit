import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/generation/generator_params.dart';
import 'package:snap_circuit/game/generation/level_generator.dart';
import 'package:snap_circuit/game/solver/solver.dart';

void main() {
  const params = GeneratorParams(
    rows: 5,
    cols: 5,
    receivers: 3,
    channels: 2,
    allowCross: true,
    lockedTiles: 2,
    emptyCells: 2,
  );

  List<GeneratedPuzzle> firstPuzzles(GeneratorParams p, int count) {
    final found = <GeneratedPuzzle>[];
    for (var seed = 0; found.length < count && seed < 500; seed++) {
      final g = LevelGenerator.generate(p, seed);
      if (g != null) found.add(g);
    }
    return found;
  }

  test('the same seed always gives the same puzzle', () {
    for (var seed = 0; seed < 30; seed++) {
      final a = LevelGenerator.generate(params, seed);
      final b = LevelGenerator.generate(params, seed);
      expect(a?.puzzle, b?.puzzle, reason: 'seed $seed');
      expect(a?.solution, b?.solution, reason: 'seed $seed');
      expect(a?.cost, b?.cost);
    }
  });

  test('different seeds give different puzzles', () {
    final boards = firstPuzzles(params, 10).map((g) => g.puzzle).toSet();
    expect(boards.length, 10);
  });

  test('generated puzzles honour every parameter', () {
    final generated = firstPuzzles(params, 25);
    expect(generated, hasLength(25));
    for (final g in generated) {
      final p = g.puzzle;
      expect(p.board.rows, 5);
      expect(p.sources, hasLength(2));
      expect(p.receivers, hasLength(3));
      expect({for (final r in p.receivers) r.channel}, hasLength(2));
      expect(p.board.tiles.where((t) => t.locked), hasLength(2));
      expect(
        p.board.tiles.where((t) => t.type == TileType.empty).length,
        greaterThanOrEqualTo(2),
      );
      expect(CircuitAnalyzer.analyze(p).isSolved, isFalse);
      expect(CircuitAnalyzer.analyze(p.withBoard(g.solution)).isSolved, isTrue);
      expect(rotationCost(p.board, g.solution), g.cost);
      final check = CircuitSolver.solve(p);
      expect(check.status, SolveStatus.optimal);
      if (g.costIsProvenMinimum) expect(check.cost, g.cost);
    }
  });

  test('cost range filters candidates', () {
    const narrow = GeneratorParams(
      rows: 4,
      cols: 4,
      receivers: 2,
      minCost: 7,
      maxCost: 8,
    );
    for (final g in firstPuzzles(narrow, 8)) {
      expect(g.cost, inInclusiveRange(7, 8));
    }
  });

  test('tees are absent when disabled', () {
    const plain = GeneratorParams(
      rows: 4,
      cols: 4,
      receivers: 1,
      allowTee: false,
    );
    for (final g in firstPuzzles(plain, 8)) {
      expect(
        g.puzzle.board.tiles.any(
          (t) => t.type == TileType.tee || t.type == TileType.cross,
        ),
        isFalse,
      );
    }
  });

  test('a solver limit falls back to the verified generator witness', () {
    final g = LevelGenerator.generate(
      params,
      firstPuzzles(params, 1).single.seed,
      limits: const SolverLimits(maxNodes: 1),
    );
    expect(g, isNotNull);
    expect(g!.solverStatus, isNot(SolveStatus.optimal));
    expect(g.costIsProvenMinimum, isFalse);
    expect(
      CircuitAnalyzer.analyze(g.puzzle.withBoard(g.solution)).isSolved,
      isTrue,
    );
  });

  group('params', () {
    test('valid params report no problems', () {
      expect(params.problems, isEmpty);
    });

    test('invalid params are rejected', () {
      const cases = [
        GeneratorParams(rows: 0, cols: 3, receivers: 1),
        GeneratorParams(rows: 3, cols: 3, receivers: 1, channels: 0),
        GeneratorParams(rows: 3, cols: 3, receivers: 1, channels: 2),
        GeneratorParams(rows: 3, cols: 3, receivers: 2, allowTee: false),
        GeneratorParams(rows: 3, cols: 3, receivers: 1, lockedTiles: -1),
        GeneratorParams(rows: 3, cols: 3, receivers: 1, minCost: 5, maxCost: 2),
        GeneratorParams(rows: 1, cols: 1, receivers: 4),
      ];
      for (final p in cases) {
        expect(p.problems, isNotEmpty);
        expect(() => LevelGenerator.generate(p, 0), throwsArgumentError);
      }
    });

    test('impossible layouts return null instead of throwing', () {
      const crowded = GeneratorParams(
        rows: 2,
        cols: 2,
        receivers: 3,
        lockedTiles: 9,
      );
      for (var seed = 0; seed < 20; seed++) {
        expect(LevelGenerator.generate(crowded, seed), isNull);
      }
    });
  });
}
