import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/solver/solver.dart';

/// Compares the solver with exhaustive enumeration on small random boards.
/// Checks proven-minimum claims and unsolvable proofs (seeded, reproducible).
void main() {
  /// Minimum tap cost over all orientation combinations, or null.
  int? bruteForce(CircuitPuzzle puzzle) {
    final tiles = puzzle.board.tiles;
    final variable = [
      for (var i = 0; i < tiles.length; i++)
        if (tiles[i].rotatesMeaningfully) i,
    ];
    int? best;
    void walk(int k, List<Tile> current, int cost) {
      if (best != null && cost >= best!) return;
      if (k == variable.length) {
        final board = Board(
          rows: puzzle.board.rows,
          cols: puzzle.board.cols,
          tiles: current,
        );
        if (CircuitAnalyzer.analyze(puzzle.withBoard(board)).isSolved) {
          best = cost;
        }
        return;
      }
      final cell = variable[k];
      var tile = tiles[cell];
      for (var turns = 0; turns < tile.type.period; turns++) {
        final next = List.of(current)..[cell] = tile;
        walk(k + 1, next, cost + turns);
        tile = tile.rotatedClockwise();
      }
    }

    walk(0, tiles, 0);
    return best;
  }

  CircuitPuzzle randomPuzzle(Random random) {
    final rows = 1 + random.nextInt(3);
    final cols = 1 + random.nextInt(3);
    const types = [
      TileType.straight,
      TileType.corner,
      TileType.corner,
      TileType.tee,
      TileType.cross,
      TileType.empty,
    ];
    final board = Board(
      rows: rows,
      cols: cols,
      tiles: List.generate(
        rows * cols,
        (_) => Tile(
          types[random.nextInt(types.length)],
          orientation: random.nextInt(4),
          locked: random.nextInt(8) == 0,
        ),
      ),
    );
    final anchors = [
      for (final position in board.positions)
        for (final side in Direction.values)
          if (board.isBoundary(position, side)) TerminalAnchor(position, side),
    ]..shuffle(random);
    final channels = 1 + random.nextInt(2);
    final sourceCount = 1 + random.nextInt(2);
    final sources = [
      for (var i = 0; i < sourceCount; i++)
        PowerSource(
          id: 's$i',
          anchor: anchors[i],
          channel: ChannelId(i % channels),
        ),
    ];
    final receiverCount =
        1 + random.nextInt(min(3, anchors.length - sourceCount));
    final receivers = [
      for (var i = 0; i < receiverCount; i++)
        Receiver(
          id: 'r$i',
          kind: DeviceKind.lamp,
          anchor: anchors[sourceCount + i],
          channel: sources[random.nextInt(sourceCount)].channel,
          required: i == 0 || random.nextInt(3) > 0,
        ),
    ];
    return CircuitPuzzle(board: board, sources: sources, receivers: receivers);
  }

  test('optimal costs and unsolvable proofs match exhaustive search', () {
    var solvable = 0;
    var unsolvable = 0;
    for (var seed = 0; seed < 400; seed++) {
      final puzzle = randomPuzzle(Random(seed));
      final expected = bruteForce(puzzle);
      final result = CircuitSolver.solve(puzzle);
      if (expected == null) {
        unsolvable++;
        expect(result.status, SolveStatus.unsolvable, reason: 'seed $seed');
      } else {
        solvable++;
        expect(result.status, SolveStatus.optimal, reason: 'seed $seed');
        expect(result.cost, expected, reason: 'seed $seed');
        expect(
          CircuitAnalyzer.analyze(puzzle.withBoard(result.solution!)).isSolved,
          isTrue,
        );
        expect(rotationCost(puzzle.board, result.solution!), expected);
      }
    }
    // Both outcomes must be exercised for the comparison to mean anything.
    expect(solvable, greaterThan(50));
    expect(unsolvable, greaterThan(50));
  });

  test('first-solution mode is verified and never below the optimum', () {
    for (var seed = 1000; seed < 1200; seed++) {
      final puzzle = randomPuzzle(Random(seed));
      final optimal = CircuitSolver.solve(puzzle);
      final first = CircuitSolver.solve(puzzle, optimize: false);
      expect(first.hasSolution, optimal.hasSolution, reason: 'seed $seed');
      if (first.hasSolution) {
        expect(first.cost, greaterThanOrEqualTo(optimal.cost!));
        expect(
          first.status == SolveStatus.optimal ? first.cost : optimal.cost,
          optimal.cost,
          reason: 'an optimal claim must equal the true optimum, seed $seed',
        );
      }
    }
  });
}
