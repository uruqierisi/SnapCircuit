import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/generation/puzzle_signature.dart';

import '../circuit/circuit_fixtures.dart';

void main() {
  const n = Direction.north;
  const e = Direction.east;
  const s = Direction.south;
  const w = Direction.west;

  String signatureOf(String grid, PowerSource src, Receiver rcv) {
    final p = puzzle(grid, sources: [src], receivers: [rcv]);
    return puzzleSignature(p, p.board);
  }

  test('mirrored copies share a signature', () {
    final base = signatureOf(
      'C2 E0\nC0 S1',
      source('s', 0, 0, w),
      receiver('r', 1, 1, e),
    );
    final mirrored = signatureOf(
      'E0 C1\nS1 C3',
      source('s', 0, 1, e),
      receiver('r', 1, 0, w),
    );
    expect(mirrored, base);
  });

  test('a quarter-turned square board collides', () {
    final base = signatureOf(
      'S1 C2\nE C0',
      source('s', 0, 0, w),
      receiver('r', 1, 1, e),
    );
    final turned = signatureOf(
      'E S0\nC1 C3',
      source('s', 0, 1, n),
      receiver('r', 1, 0, s),
    );
    expect(turned, base);
  });

  test('unpowered decoys do not change the signature', () {
    final plain = signatureOf(
      'S1 S1\nC0 T1',
      source('s', 0, 0, w),
      receiver('r', 0, 1, e),
    );
    final otherDecoys = signatureOf(
      'S1 S1\nX0 S0',
      source('s', 0, 0, w),
      receiver('r', 0, 1, e),
    );
    final emptyCell = signatureOf(
      'S1 S1\nE0 S0',
      source('s', 0, 0, w),
      receiver('r', 0, 1, e),
    );
    expect(otherDecoys, plain);
    expect(emptyCell, isNot(plain), reason: 'empty cells shape the board');
  });

  test('rectangular boards collide under their four symmetries', () {
    final base = signatureOf(
      'S1 S1 C2',
      source('s', 0, 0, w),
      receiver('r', 0, 2, s),
    );
    final mirrored = signatureOf(
      'C1 S1 S1',
      source('s', 0, 2, e),
      receiver('r', 0, 0, s),
    );
    final flipped = signatureOf(
      'S1 S1 C3',
      source('s', 0, 0, w),
      receiver('r', 0, 2, n),
    );
    expect(mirrored, base);
    expect(flipped, base);
  });

  test('different layouts and channels differ', () {
    final a = signatureOf(
      'S1 S1',
      source('s', 0, 0, w),
      receiver('r', 0, 1, e),
    );
    final b = signatureOf(
      'S1 C3',
      source('s', 0, 0, w),
      receiver('r', 0, 1, n),
    );
    final c = signatureOf(
      'S1 S1',
      source('s', 0, 0, w, 1),
      receiver('r', 0, 1, e, channel: 1),
    );
    expect({a, b, c}, hasLength(3));
  });
}
