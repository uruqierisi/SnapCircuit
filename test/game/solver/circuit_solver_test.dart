import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/solver/solver.dart';

import '../circuit/circuit_fixtures.dart';

void main() {
  const n = Direction.north;
  const e = Direction.east;
  const s = Direction.south;
  const w = Direction.west;

  void expectVerified(CircuitPuzzle p, SolveResult result) {
    final solution = result.solution!;
    expect(CircuitAnalyzer.analyze(p.withBoard(solution)).isSolved, isTrue);
    expect(rotationCost(p.board, solution), result.cost);
  }

  group('finds verified solutions', () {
    test('a single wrong straight costs one tap and is proven optimal', () {
      final p = puzzle(
        'S1 S0 S1',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 0, 2, e)],
      );
      final result = CircuitSolver.solve(p);
      expect(result.status, SolveStatus.optimal);
      expect(result.cost, 1);
      expect(result.costIsProvenMinimum, isTrue);
      expectVerified(p, result);
    });

    test('an already solved board costs zero', () {
      final p = puzzle(
        'S1 S1',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 0, 1, e)],
      );
      final result = CircuitSolver.solve(p);
      expect(result.status, SolveStatus.optimal);
      expect(result.cost, 0);
      expect(result.solution, p.board);
    });

    test('counts clockwise-only taps: a corner may need three', () {
      // (0,0) must become W+S (C2); it starts at C3 (W+N): 3 taps.
      final p = puzzle(
        'C3 E\nC0 S1',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 1, 1, e)],
      );
      final result = CircuitSolver.solve(p);
      expect(result.cost, 3);
      expectVerified(p, result);
    });

    test('locked tiles never change in the solution', () {
      final p = puzzle(
        'C2L S0\nC1 C2L',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 1, 1, s)],
      );
      final result = CircuitSolver.solve(p);
      expect(result.cost, 3);
      expect(result.solution!.tiles[0], p.board.tiles[0]);
      expect(result.solution!.tiles[3], p.board.tiles[3]);
      expectVerified(p, result);
    });

    test('keeps two channels apart', () {
      final p = puzzle(
        'S0 S0\nS0 S0',
        sources: [source('a', 0, 0, w), source('b', 1, 0, w, 1)],
        receivers: [
          receiver('ra', 0, 1, e),
          receiver('rb', 1, 1, e, channel: 1),
        ],
      );
      final result = CircuitSolver.solve(p);
      expect(result.cost, 4);
      expectVerified(p, result);
    });

    test('solves from a player-modified state, not from a stored witness', () {
      final p = puzzle(
        'S1 C2 E\nE S0 E\nE C0 S1',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 2, 2, e)],
      );
      expect(CircuitSolver.solve(p).cost, 0);
      var played = p.board;
      for (final cell in [const GridPosition(1, 1), const GridPosition(2, 1)]) {
        played = (played.rotate(cell) as Rotated).board;
      }
      final modified = p.withBoard(played);
      final result = CircuitSolver.solve(modified);
      expect(result.status, SolveStatus.optimal);
      expect(result.cost, 1 + 3);
      expectVerified(modified, result);
    });
  });

  group('proves or admits failure honestly', () {
    test('a locked tile that can never face its receiver is unsolvable', () {
      final p = puzzle(
        'S1 S0L',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 0, 1, e)],
      );
      final result = CircuitSolver.solve(p);
      expect(result.status, SolveStatus.unsolvable);
      expect(result.hasSolution, isFalse);
    });

    test('an empty column cutting every route is unsolvable', () {
      final p = puzzle(
        'C0 E C0\nC0 E C0',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 1, 2, e)],
      );
      expect(CircuitSolver.solve(p).status, SolveStatus.unsolvable);
    });

    test('forced channel mixing is unsolvable', () {
      // One cross joins everything: both channels must meet.
      final p = puzzle(
        'X0',
        sources: [source('a', 0, 0, w), source('b', 0, 0, n, 1)],
        receivers: [receiver('r', 0, 0, e)],
      );
      expect(CircuitSolver.solve(p).status, SolveStatus.unsolvable);
    });

    test('an all-corner board that cannot route straight is unsolvable', () {
      final p = puzzle(
        'C0 C0 C0 C0\nC0 C0 C0 C0\nC0 C0 C0 C0\nC0 C0 C0 C0',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 3, 3, e)],
      );
      expect(CircuitSolver.solve(p).status, SolveStatus.unsolvable);
    });

    test('running out of nodes is unknown, never unsolvable', () {
      final p = puzzle(
        'T0 T0 T0 T0\nT0 T0 T0 T0\nT0 T0 T0 T0\nT0 T0 T0 T0',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 3, 3, e)],
      );
      final result = CircuitSolver.solve(
        p,
        limits: const SolverLimits(maxNodes: 2),
      );
      expect(result.status, SolveStatus.unknown);
      expect(result.hasSolution, isFalse);
      expect(result.nodesExplored, 2, reason: 'never past the limit');
      expect(CircuitSolver.solve(p).hasSolution, isTrue);
    });

    test('first-solution mode never claims a lower cost than optimal', () {
      final p = puzzle(
        'C3 C1 C0 C2\nT2 S0 C3 T1\nC1 C2 T0 C0\nS1 C3 C1 C2',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 3, 3, e), receiver('q', 0, 3, n)],
      );
      final first = CircuitSolver.solve(p, optimize: false);
      final best = CircuitSolver.solve(p);
      expect(best.status, SolveStatus.optimal);
      expect(first.cost, greaterThanOrEqualTo(best.cost!));
      if (first.status == SolveStatus.optimal) expect(first.cost, best.cost);
      expectVerified(p, first);
    });
  });

  test('is deterministic', () {
    final p = puzzle(
      'C3 C1 C0\nT2 S0 C3\nC1 C2 T0',
      sources: [source('s', 0, 0, w)],
      receivers: [receiver('r', 2, 2, e)],
    );
    final a = CircuitSolver.solve(p);
    final b = CircuitSolver.solve(p);
    expect(b.cost, a.cost);
    expect(b.nodesExplored, a.nodesExplored);
    expect(b.solution, a.solution);
    expect(a.toString(), contains('optimal'));
  });

  test('solveInBackground matches solve', () async {
    final p = puzzle(
      'C3 C1 C0\nT2 S0 C3\nC1 C2 T0',
      sources: [source('s', 0, 0, w)],
      receivers: [receiver('r', 2, 2, e)],
    );
    final background = await CircuitSolver.solveInBackground(p);
    final direct = CircuitSolver.solve(p);
    expect(background.cost, direct.cost);
    expect(background.solution, direct.solution);
  });

  group('rotationCost', () {
    test('counts per-tile clockwise taps', () {
      expect(rotationCost(parseBoard('C0 S1'), parseBoard('C3 S0')), 4);
    });

    test('rejects incompatible boards', () {
      expect(
        () => rotationCost(parseBoard('C0'), parseBoard('C0 C0')),
        throwsArgumentError,
      );
      expect(
        () => rotationCost(parseBoard('C0'), parseBoard('S0')),
        throwsArgumentError,
      );
      expect(
        () => rotationCost(parseBoard('C0L'), parseBoard('C1L')),
        throwsArgumentError,
      );
    });
  });
}
