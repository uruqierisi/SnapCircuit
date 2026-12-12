import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

import 'circuit_fixtures.dart';

List<PuzzleIssueCode> codes({
  required List<PowerSource> sources,
  required List<Receiver> receivers,
  String grid = 'S1 S1',
}) => CircuitPuzzle.validate(
  board: parseBoard(grid),
  sources: sources,
  receivers: receivers,
).map((issue) => issue.code).toList();

void main() {
  const w = Direction.west;
  const e = Direction.east;
  const n = Direction.north;

  test('a well-formed puzzle has no issues', () {
    expect(
      codes(
        sources: [source('s', 0, 0, w)],
        receivers: [receiver('r', 0, 1, e)],
      ),
      isEmpty,
    );
  });

  test('terminals must face outward from boundary cells', () {
    expect(
      codes(
        sources: [source('s', 0, 0, e)],
        receivers: [receiver('r', 0, 5, e)],
      ),
      [
        PuzzleIssueCode.terminalNotOnBoundary,
        PuzzleIssueCode.terminalNotOnBoundary,
      ],
    );
  });

  test('anchors and ids must be unique', () {
    expect(
      codes(
        sources: [source('s', 0, 0, w), source('s', 0, 0, w)],
        receivers: [receiver('r', 0, 1, e), receiver('r', 0, 1, n)],
      ),
      [
        PuzzleIssueCode.duplicateSourceId,
        PuzzleIssueCode.duplicateTerminalAnchor,
        PuzzleIssueCode.duplicateReceiverId,
      ],
    );
  });

  test('needs a source and a required receiver', () {
    expect(
      codes(
        sources: const [],
        receivers: [receiver('r', 0, 1, e, required: false)],
      ),
      [PuzzleIssueCode.noSources, PuzzleIssueCode.noRequiredReceivers],
    );
  });

  test('each required receiver channel needs a source of that channel', () {
    expect(
      codes(
        sources: [source('s', 0, 0, w)],
        receivers: [
          receiver('r', 0, 1, e, channel: 2),
          receiver('opt', 0, 1, n, channel: 3, required: false),
        ],
      ),
      [PuzzleIssueCode.missingSourceForChannel],
    );
  });

  test('the constructor throws with every issue and toString lists them', () {
    expect(
      () => puzzle('S1', sources: const [], receivers: const []),
      throwsA(
        isA<InvalidPuzzleException>()
            .having((e) => e.issues, 'issues', hasLength(2))
            .having((e) => e.toString(), 'toString', contains('noSources')),
      ),
    );
  });

  test('withBoard keeps terminals and enforces dimensions', () {
    final p = puzzle(
      'S0 S0',
      sources: [source('s', 0, 0, w)],
      receivers: [receiver('r', 0, 1, e)],
    );
    final next = p.withBoard(parseBoard('S1 S1'));
    expect(next.sources, p.sources);
    expect(next.receivers, p.receivers);
    expect(next.board, parseBoard('S1 S1'));
    expect(() => p.withBoard(parseBoard('S1')), throwsArgumentError);
    expect(() => p.sources.add(source('x', 0, 0, n)), throwsUnsupportedError);
  });

  test('terminal value types have equality and readable strings', () {
    expect(source('s', 0, 0, w, 1), source('s', 0, 0, w, 1));
    expect(source('s', 0, 0, w).hashCode, source('s', 0, 0, w).hashCode);
    expect(receiver('r', 0, 1, e), receiver('r', 0, 1, e));
    expect(receiver('r', 0, 1, e).hashCode, receiver('r', 0, 1, e).hashCode);
    expect(
      receiver('r', 0, 1, e),
      isNot(receiver('r', 0, 1, e, required: false)),
    );
    expect(source('s', 0, 0, w).toString(), 'PowerSource(s @(0,0)W ch0)');
    expect(
      receiver('r', 0, 1, e, required: false, kind: DeviceKind.fan).toString(),
      'Receiver(r fan @(0,1)E ch0 optional)',
    );
    expect(DeviceKind.fromName('robot'), DeviceKind.robot);
    expect(() => DeviceKind.fromName('toaster'), throwsFormatException);
    expect(
      const PuzzleIssue(PuzzleIssueCode.noSources, 'x').toString(),
      'noSources: x',
    );
  });
}
