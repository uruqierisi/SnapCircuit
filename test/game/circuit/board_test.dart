import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

import 'circuit_fixtures.dart';

void main() {
  group('Board construction', () {
    test('rejects empty or mismatched dimensions', () {
      expect(
        () => Board(rows: 0, cols: 3, tiles: const []),
        throwsArgumentError,
      );
      expect(
        () => Board(rows: 2, cols: 2, tiles: [Tile.empty()]),
        throwsArgumentError,
      );
      expect(() => Board.fromRows(const []), throwsArgumentError);
      expect(
        () => Board.fromRows([
          [Tile.empty(), Tile.empty()],
          [Tile.empty()],
        ]),
        throwsArgumentError,
      );
    });

    test('tiles are unmodifiable', () {
      final board = parseBoard('S0 S0');
      expect(() => board.tiles[0] = Tile.empty(), throwsUnsupportedError);
    });

    test('ids are row-major indices and round-trip with positions', () {
      final board = parseBoard('E E E\nE E E');
      expect(board.cellCount, 6);
      expect(board.idOf(const GridPosition(1, 2)), 5);
      expect(board.positionOf(4), const GridPosition(1, 1));
      for (final position in board.positions) {
        expect(board.positionOf(board.idOf(position)), position);
      }
      expect(() => board.idOf(const GridPosition(2, 0)), throwsRangeError);
      expect(() => board.positionOf(6), throwsRangeError);
    });

    test('isBoundary only accepts outward-facing sides of edge cells', () {
      final board = parseBoard('E E\nE E');
      expect(
        board.isBoundary(const GridPosition(0, 0), Direction.north),
        isTrue,
      );
      expect(
        board.isBoundary(const GridPosition(0, 0), Direction.west),
        isTrue,
      );
      expect(
        board.isBoundary(const GridPosition(0, 0), Direction.east),
        isFalse,
      );
      expect(
        board.isBoundary(const GridPosition(1, 1), Direction.south),
        isTrue,
      );
      expect(
        board.isBoundary(const GridPosition(2, 1), Direction.south),
        isFalse,
      );
    });
  });

  group('Board.rotate', () {
    test(
      'rotates an unlocked tile into a new board, leaving the old intact',
      () {
        final board = parseBoard('C0 S0');
        final outcome = board.rotate(const GridPosition(0, 0));
        expect(outcome, isA<Rotated>());
        final rotated = (outcome as Rotated).board;
        expect(rotated.tileAt(const GridPosition(0, 0)).orientation, 1);
        expect(board.tileAt(const GridPosition(0, 0)).orientation, 0);
        expect(
          rotated.tileAt(const GridPosition(0, 1)),
          Tile(TileType.straight),
        );
      },
    );

    test('locked tiles are reported and keep their orientation', () {
      final board = parseBoard('C2L');
      final outcome = board.rotate(const GridPosition(0, 0));
      expect(outcome, isA<RotationBlockedLocked>());
      expect(outcome.position, const GridPosition(0, 0));
    });

    test('cross and empty tiles report no effect', () {
      final board = parseBoard('X0 E');
      expect(
        board.rotate(const GridPosition(0, 0)),
        isA<RotationWithoutEffect>(),
      );
      expect(
        board.rotate(const GridPosition(0, 1)),
        isA<RotationWithoutEffect>(),
      );
    });

    test('four rotations restore the original board', () {
      var board = parseBoard('T1 C3\nS1 E');
      for (var i = 0; i < 4; i++) {
        board = (board.rotate(const GridPosition(0, 0)) as Rotated).board;
      }
      expect(board, parseBoard('T1 C3\nS1 E'));
    });
  });

  group('Board.connects', () {
    test('needs reciprocal ports', () {
      final board = parseBoard('S1 S1 S0');
      expect(board.connects(const GridPosition(0, 0), Direction.east), isTrue);
      expect(board.connects(const GridPosition(0, 1), Direction.west), isTrue);
      // (0,1) exposes east but (0,2) is vertical: no connection.
      expect(board.connects(const GridPosition(0, 1), Direction.east), isFalse);
    });

    test('is false toward the outside of the board', () {
      final board = parseBoard('X0');
      for (final d in Direction.values) {
        expect(board.connects(const GridPosition(0, 0), d), isFalse);
      }
    });
  });

  test('equality, hashCode and toString', () {
    expect(parseBoard('S1 C2L'), parseBoard('S1 C2L'));
    expect(parseBoard('S1 C2L').hashCode, parseBoard('S1 C2L').hashCode);
    expect(parseBoard('S1 C2L'), isNot(parseBoard('S1 C2')));
    expect(parseBoard('S1 C2'), isNot(parseBoard('S1\nC2')));
    expect(parseBoard('S1 C2\nE X0').toString(), 'S1 C2\nE0 X0');
  });
}
