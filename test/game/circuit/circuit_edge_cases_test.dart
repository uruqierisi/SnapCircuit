import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

import 'circuit_fixtures.dart';

/// Edge cases added after the independent engine review (2026-12-12).
void main() {
  const n = Direction.north;
  const e = Direction.east;
  const s = Direction.south;
  const w = Direction.west;
  GridPosition p(int row, int col) => GridPosition(row, col);

  group('canonical tile equality', () {
    test('tiles with identical ports and lock are equal', () {
      expect(
        Tile(TileType.straight, orientation: 1),
        Tile(TileType.straight, orientation: 3),
      );
      expect(Tile(TileType.cross, orientation: 2), Tile(TileType.cross));
      expect(Tile(TileType.empty, orientation: 3).orientation, 0);
      expect(
        Tile(TileType.straight, orientation: 3).hashCode,
        Tile(TileType.straight, orientation: 1).hashCode,
      );
    });

    test('two taps on a straight tile restore an equal board', () {
      var board = parseBoard('S1');
      for (var i = 0; i < 2; i++) {
        board = (board.rotate(p(0, 0)) as Rotated).board;
      }
      expect(board, parseBoard('S1'));
      expect(board.hashCode, parseBoard('S1').hashCode);
    });

    test('orientation 3 wraps to 0 on rotation', () {
      expect(
        Tile(TileType.corner, orientation: 3).rotatedClockwise(),
        Tile(TileType.corner),
      );
    });
  });

  group('locked tiles and player reachability', () {
    test('a locked tile can only show its current ports', () {
      final locked = Tile(TileType.corner, locked: true);
      expect(locked.reachablePorts, [locked.ports]);
      expect(locked.turnsToReach(locked.ports), 0);
      expect(locked.turnsToReach(locked.rotatedClockwise().ports), isNull);
    });

    test('locked cross and locked empty report blocked, not no-effect', () {
      final board = parseBoard('X0L E0L');
      expect(board.rotate(p(0, 0)), isA<RotationBlockedLocked>());
      expect(board.rotate(p(0, 1)), isA<RotationBlockedLocked>());
    });
  });

  group('boundaries', () {
    test('a 1x1 cross with terminals on all four sides', () {
      final a = analyze(
        'X0',
        sources: [source('s', 0, 0, w)],
        receivers: [
          receiver('n', 0, 0, n),
          receiver('e', 0, 0, e),
          receiver('s', 0, 0, s),
        ],
      );
      expect(a.isSolved, isTrue);
      expect(a.flowDepthAt(p(0, 0)), 0);
    });

    test('a corner cell with a source and a receiver on two sides', () {
      final a = analyze(
        'C3 E\nE E',
        sources: [source('s', 0, 0, n)],
        receivers: [receiver('r', 0, 0, w)],
      );
      expect(a.isSolved, isTrue);
    });

    test('1xN and Nx1 straight runs power end to end', () {
      final row = analyze(
        'S1 S1 S1 S1 S1',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 0, 4, e)],
      );
      final column = analyze(
        'S0\nS0\nS0\nS0',
        sources: [source('s', 0, 0, n)],
        receivers: [receiver('r', 3, 0, s)],
      );
      expect(row.isSolved, isTrue);
      expect(row.flowDepthAt(p(0, 4)), 4);
      expect(column.isSolved, isTrue);
    });
  });

  group('multiple sources and channels', () {
    test('an unattached source adds no channel to its component', () {
      final a = analyze(
        'S1 S1',
        sources: [source('a', 0, 0, w), source('b', 0, 0, n, 1)],
        receivers: [receiver('r', 0, 1, e)],
      );
      expect(a.attachedSourceIds, {'a'});
      expect(a.channelsAt(p(0, 1)), {ChannelId.primary});
      expect(a.receiverState('r'), ReceiverState.powered);
    });

    test('three channels in one component: own ones conflict, a foreign '
        'receiver is wrongChannel', () {
      final a = analyze(
        'E S0 C1\nS1 X0 X0\nE S0 E',
        sources: [
          source('a', 1, 0, w),
          source('b', 0, 1, n, 1),
          source('c', 2, 1, s, 2),
        ],
        receivers: [
          receiver('ra', 1, 2, e),
          receiver('rd', 0, 2, e, channel: 3, required: false),
        ],
      );
      expect(a.channelsAt(p(1, 1)), {
        const ChannelId(0),
        const ChannelId(1),
        const ChannelId(2),
      });
      expect(a.receiverState('ra'), ReceiverState.conflicted);
      expect(a.receiverState('rd'), ReceiverState.wrongChannel);
      expect(a.isSolved, isFalse);
    });

    test('a short in one component leaves another component powered', () {
      final a = analyze(
        'T1 S1\nT3 S1\nS1 S1',
        sources: [
          source('a', 0, 0, w),
          source('b', 1, 0, w, 1),
          source('c', 2, 0, w, 1),
        ],
        receivers: [
          receiver('rb', 1, 1, e, channel: 1),
          receiver('rc', 2, 1, e, channel: 1),
        ],
      );
      expect(a.receiverState('rb'), ReceiverState.conflicted);
      expect(a.receiverState('rc'), ReceiverState.powered);
      expect(a.poweredRequiredCount, 1);
    });

    test('channel order is ascending regardless of source order', () {
      String channels(List<PowerSource> sources) => analyze(
        'S1 X0 S1',
        sources: sources,
        receivers: [receiver('r', 0, 1, n)],
      ).channelsAt(p(0, 1)).map((c) => c.value).join(',');
      final a = source('a', 0, 0, w, 2);
      final b = source('b', 0, 2, e);
      expect(channels([a, b]), '0,2');
      expect(channels([b, a]), '0,2');
    });

    test('flow depth is the minimum over sources, also on a cycle', () {
      final a = analyze(
        'T1 C2\nC0 T3',
        sources: [source('a', 0, 0, w), source('b', 1, 1, e)],
        receivers: [receiver('r', 0, 1, n, required: true)],
      );
      expect(a.flowDepthAt(p(0, 0)), 0);
      expect(a.flowDepthAt(p(1, 1)), 0);
      expect(a.flowDepthAt(p(0, 1)), 1);
      expect(a.flowDepthAt(p(1, 0)), 1);
    });
  });

  group('validation edge cases', () {
    test('negative channels are rejected', () {
      expect(
        CircuitPuzzle.validate(
          board: parseBoard('S1 S1'),
          sources: [source('s', 0, 0, w, -1)],
          receivers: [receiver('r', 0, 1, e, channel: -1)],
        ).map((i) => i.code),
        [PuzzleIssueCode.invalidChannel, PuzzleIssueCode.invalidChannel],
      );
    });

    test('off-board terminal cells are reported, not thrown', () {
      expect(
        CircuitPuzzle.validate(
          board: parseBoard('S1'),
          sources: [source('s', -1, 0, n)],
          receivers: [receiver('r', 0, 5, e)],
        ).map((i) => i.code),
        everyElement(PuzzleIssueCode.terminalNotOnBoundary),
      );
    });

    test('a source and a receiver may share an id namespace-separately', () {
      expect(
        CircuitPuzzle.validate(
          board: parseBoard('S1'),
          sources: [source('x', 0, 0, w)],
          receivers: [receiver('x', 0, 0, e)],
        ),
        isEmpty,
      );
    });
  });

  group('immutability', () {
    test('mutating constructor inputs afterwards changes nothing', () {
      final tiles = [Tile(TileType.straight, orientation: 1)];
      final sources = [source('s', 0, 0, w)];
      final receivers = [receiver('r', 0, 0, e)];
      final board = Board(rows: 1, cols: 1, tiles: tiles);
      final puzzle = CircuitPuzzle(
        board: board,
        sources: sources,
        receivers: receivers,
      );
      tiles[0] = Tile.empty();
      sources.clear();
      receivers.clear();
      expect(board.tiles.single, Tile(TileType.straight, orientation: 1));
      expect(puzzle.sources, hasLength(1));
      expect(puzzle.receivers, hasLength(1));
      expect(CircuitAnalyzer.analyze(puzzle).isSolved, isTrue);
    });

    test('exposed collections are unmodifiable', () {
      final p0 = puzzle(
        'S1',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 0, 0, e)],
      );
      final a = CircuitAnalyzer.analyze(p0);
      expect(() => p0.receivers.clear(), throwsUnsupportedError);
      expect(() => a.requiredReceiverIds.clear(), throwsUnsupportedError);
      final error = InvalidPuzzleException([
        const PuzzleIssue(PuzzleIssueCode.noSources, 'x'),
      ]);
      expect(() => error.issues.clear(), throwsUnsupportedError);
    });
  });

  test('CircuitPuzzle has value equality and a summary string', () {
    CircuitPuzzle make() => puzzle(
      'S1 S1',
      sources: [source('s', 0, 0, w)],
      receivers: [receiver('r', 0, 1, e)],
    );
    expect(make(), make());
    expect(make().hashCode, make().hashCode);
    expect(make(), isNot(make().withBoard(parseBoard('S0 S1'))));
    expect(
      make(),
      isNot(
        puzzle(
          'S1 S1',
          sources: [source('s', 0, 0, w)],
          receivers: [receiver('r2', 0, 1, e)],
        ),
      ),
    );
    expect(make().toString(), 'CircuitPuzzle(1x2, 1 sources, 1 receivers)');
  });
}
