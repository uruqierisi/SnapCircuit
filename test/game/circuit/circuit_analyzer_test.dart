import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

import 'circuit_fixtures.dart';

void main() {
  const n = Direction.north;
  const e = Direction.east;
  const s = Direction.south;
  const w = Direction.west;
  GridPosition p(int row, int col) => GridPosition(row, col);

  group('single path', () {
    test('a straight line powers the receiver and solves the level', () {
      final a = analyze(
        'S1 S1 S1',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 0, 2, e)],
      );
      expect(a.receiverState('r'), ReceiverState.powered);
      expect(a.isSolved, isTrue);
      expect(a.poweredRequiredCount, 1);
      expect([for (var c = 0; c < 3; c++) a.flowDepthAt(p(0, c))], [0, 1, 2]);
      expect(a.attachedSourceIds, {'s'});
    });

    test('a mismatched port breaks the circuit', () {
      final a = analyze(
        'S1 S0 S1',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 0, 2, e)],
      );
      expect(a.receiverState('r'), ReceiverState.unpowered);
      expect(a.isPowered(p(0, 0)), isTrue);
      expect(a.isPowered(p(0, 1)), isFalse);
      expect(a.flowDepthAt(p(0, 2)), isNull);
      expect(a.isSolved, isFalse);
    });

    test('electricity cannot jump over an empty cell', () {
      final a = analyze(
        'S1 E S1',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 0, 2, e)],
      );
      expect(a.receiverState('r'), ReceiverState.unpowered);
    });

    test('a source the boundary cell does not face feeds nothing', () {
      final a = analyze(
        'S0 S1',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 0, 1, e)],
      );
      expect(a.attachedSourceIds, isEmpty);
      expect(a.isPowered(p(0, 0)), isFalse);
    });

    test('a receiver the boundary cell does not face stays unpowered', () {
      final a = analyze(
        'S1 C2',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 0, 1, e)],
      );
      expect(a.isPowered(p(0, 1)), isTrue);
      expect(a.receiverState('r'), ReceiverState.unpowered);
    });

    test('locked tiles conduct in their fixed orientation', () {
      final a = analyze(
        'S1 S1L S1',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 0, 2, e)],
      );
      expect(a.isSolved, isTrue);
    });
  });

  group('topology', () {
    test('cycles terminate and share one component', () {
      // Tee (E+S+W) fed from the west, closing a 2x2 loop of corners.
      final a = analyze(
        'T1 C2\nC0 C3',
        sources: [source('s', 0, 0, w)],
        receivers: [
          receiver('r', 1, 1, s, required: false),
          receiver('q', 0, 1, n, required: false),
          receiver('must', 0, 0, n),
        ],
      );
      final component = a.componentAt(p(0, 0));
      for (final cell in [p(0, 1), p(1, 0), p(1, 1)]) {
        expect(a.componentAt(cell), component);
      }
      expect(a.flowDepthAt(p(1, 1)), 2);
      expect(a.componentCount, 1);
    });

    test('a tee branch powers two receivers', () {
      final a = analyze(
        'S1 T1 S1\nE S0 E',
        sources: [source('s', 1, 1, s)],
        receivers: [
          receiver('left', 0, 0, w),
          receiver('right', 0, 2, e, kind: DeviceKind.fan),
        ],
      );
      expect(a.receiverState('left'), ReceiverState.powered);
      expect(a.receiverState('right'), ReceiverState.powered);
      expect(a.isSolved, isTrue);
    });

    test('a cross joins all four ports into one junction', () {
      final a = analyze(
        'E S0 E\nS1 X0 S1\nE S0 E',
        sources: [source('s', 1, 0, w)],
        receivers: [
          receiver('n', 0, 1, n),
          receiver('e', 1, 2, e),
          receiver('s', 2, 1, s),
        ],
      );
      expect(a.isSolved, isTrue);
      expect(a.flowDepthAt(p(1, 1)), 1);
    });

    test('dangling ports do not prevent a win', () {
      // Tee W+N+E: its north port leads off the board with no terminal.
      final a = analyze(
        'S1 T3',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 0, 1, e)],
      );
      expect(a.isSolved, isTrue);
    });

    test('any valid solution is accepted, not just one orientation set', () {
      final receivers = [receiver('r', 1, 1, e)];
      final sources = [source('s', 0, 0, w)];
      // Route over the top-right corner.
      final top = analyze(
        'T1 C2\nC1 T3',
        sources: sources,
        receivers: receivers,
      );
      // Route down the left side instead.
      final left = analyze(
        'T1 C1\nC0 T1',
        sources: sources,
        receivers: receivers,
      );
      expect(top.isSolved, isTrue);
      expect(left.isSolved, isTrue);
    });

    test('unpowered tiles elsewhere do not block a win', () {
      final a = analyze(
        'S1 S1\nC0 C3',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 0, 1, e)],
      );
      expect(a.isPowered(p(1, 0)), isFalse);
      expect(a.isSolved, isTrue);
    });
  });

  group('channels', () {
    test('independent channels power their own receivers', () {
      final a = analyze(
        'S1 S1\nS1 S1',
        sources: [source('a', 0, 0, w), source('b', 1, 0, w, 1)],
        receivers: [
          receiver('ra', 0, 1, e),
          receiver('rb', 1, 1, e, channel: 1),
        ],
      );
      expect(a.receiverStates.values, everyElement(ReceiverState.powered));
      expect(a.channelsAt(p(1, 1)), {const ChannelId(1)});
      expect(a.isShorted(p(0, 0)), isFalse);
      expect(a.isSolved, isTrue);
    });

    test('channels never merge: a shared component is conflicted', () {
      final a = analyze(
        'T1 S1\nT3 S1',
        sources: [source('a', 0, 0, w), source('b', 1, 0, w, 1)],
        receivers: [
          receiver('ra', 0, 1, e),
          receiver('rb', 1, 1, e, channel: 1),
        ],
      );
      expect(a.receiverState('ra'), ReceiverState.conflicted);
      expect(a.receiverState('rb'), ReceiverState.conflicted);
      expect(a.isShorted(p(0, 1)), isTrue);
      expect(a.isSolved, isFalse);
    });

    test('a receiver reached only by another channel is wrongChannel', () {
      final a = analyze(
        'S1 S1',
        sources: [source('main', 0, 0, n), source('other', 0, 0, w, 1)],
        receivers: [receiver('r', 0, 1, e)],
      );
      expect(a.attachedSourceIds, {'other'});
      expect(a.receiverState('r'), ReceiverState.wrongChannel);
    });

    test('two sources of the same channel are not a short', () {
      final a = analyze(
        'S1 S1 S1',
        sources: [source('a', 0, 0, w), source('b', 0, 2, e)],
        receivers: [
          receiver('r', 0, 1, n, required: false),
          receiver('q', 0, 1, s),
        ],
      );
      expect(a.isShorted(p(0, 1)), isFalse);
      expect(a.flowDepthAt(p(0, 1)), 1);
      expect(a.flowDepthAt(p(0, 2)), 0);
    });
  });

  group('win condition', () {
    test('optional receivers do not block a win', () {
      final a = analyze(
        'S1 S1\nE E',
        sources: [source('s', 0, 0, w)],
        receivers: [
          receiver('r', 0, 1, e),
          receiver('bonus', 1, 1, e, required: false),
        ],
      );
      expect(a.receiverState('bonus'), ReceiverState.unpowered);
      expect(a.requiredReceiverIds, {'r'});
      expect(a.isSolved, isTrue);
    });

    test('every required receiver must be powered', () {
      final a = analyze(
        'S1 S1\nE E',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 0, 1, e), receiver('r2', 1, 1, e)],
      );
      expect(a.poweredRequiredCount, 1);
      expect(a.isSolved, isFalse);
    });

    test('rotating the last wrong tile completes the level', () {
      final p0 = puzzle(
        'S1 S0 S1',
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 0, 2, e)],
      );
      expect(CircuitAnalyzer.analyze(p0).isSolved, isFalse);
      final rotated = (p0.board.rotate(p(0, 1)) as Rotated).board;
      expect(CircuitAnalyzer.analyze(p0.withBoard(rotated)).isSolved, isTrue);
    });
  });

  group('queries', () {
    final a = analyze(
      'S1',
      sources: [source('s', 0, 0, w)],
      receivers: [receiver('r', 0, 0, e)],
    );

    test('reject positions outside the board and unknown receivers', () {
      expect(() => a.componentAt(p(1, 0)), throwsRangeError);
      expect(() => a.flowDepthAt(p(0, -1)), throwsRangeError);
      expect(() => a.receiverState('nope'), throwsArgumentError);
    });

    test('results are unmodifiable', () {
      expect(
        () => a.receiverStates['x'] = ReceiverState.powered,
        throwsUnsupportedError,
      );
      expect(
        () => a.channelsAt(p(0, 0)).add(const ChannelId(9)),
        throwsUnsupportedError,
      );
      expect(() => a.attachedSourceIds.clear(), throwsUnsupportedError);
    });
  });
}
