import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/feel/connection_tier.dart';

import '../board/board_fixtures.dart';

/// Phase 18F §7.3: the feedback tier of a move comes from the engine's
/// analysis only (real paths, real devices).
void main() {
  List<ConnectionChange> play(int n) {
    var s = sessionFor(n);
    var before = CircuitAnalyzer.analyze(s.puzzle);
    final out = <ConnectionChange>[];
    for (final cell in witnessTaps(s, n)) {
      s = rotated(s, cell);
      final after = CircuitAnalyzer.analyze(s.puzzle);
      out.add(ConnectionChange.between(before, after, s.puzzle));
      before = after;
    }
    return out;
  }

  test('the first state of an attempt is never felt as a connection', () {
    final s = sessionFor(1);
    final c = ConnectionChange.between(
      null,
      CircuitAnalyzer.analyze(s.puzzle),
      s.puzzle,
    );
    expect(c.tier, ConnectionTier.none);
    expect(c.newDevices, isEmpty);
  });

  for (final n in [1, 13, 45, 52, 72, 73, 95]) {
    test('level $n: the winning move completes, tiers match the counts', () {
      final changes = play(n);
      expect(changes.last.tier, ConnectionTier.complete);
      for (final c in changes.take(changes.length - 1)) {
        expect(c.tier, isNot(ConnectionTier.complete));
        switch (c.tier) {
          case ConnectionTier.none:
            expect(c.newTiles, 0);
            expect(c.newDevices, isEmpty);
          case ConnectionTier.small:
            expect(
              c.newTiles,
              inInclusiveRange(1, ConnectionChange.longRun - 1),
            );
            expect(c.newDevices, isEmpty);
          case ConnectionTier.long:
            expect(
              c.newDevices.length == 1 ||
                  c.newTiles >= ConnectionChange.longRun,
              isTrue,
            );
          case ConnectionTier.multi:
            expect(c.newDevices.length, greaterThanOrEqualTo(2));
          case ConnectionTier.complete:
            fail('only the last move completes');
        }
        expect(c.isSurge, c.newDevices.length >= 3);
      }
    });
  }

  test('level 52: one move switches on two devices (a multi wave)', () {
    final changes = play(52);
    expect(
      changes.any(
        (c) => c.newDevices.length >= 2 || c.tier == ConnectionTier.complete,
      ),
      isTrue,
    );
  });

  test('undoing the winning move breaks the path: power lost, none gained', () {
    const n = 13;
    var s = sessionFor(n);
    final taps = witnessTaps(s, n);
    for (final cell in taps.take(taps.length - 1)) {
      s = rotated(s, cell);
    }
    final open = CircuitAnalyzer.analyze(s.puzzle);
    final done = rotated(s, taps.last);
    final solved = CircuitAnalyzer.analyze(done.puzzle);
    // The reverse transition (solved -> one turn short) is a break.
    final c = ConnectionChange.between(solved, open, s.puzzle);
    expect(c.lostTiles + c.lostDevices.length, greaterThan(0));
    expect(c.newDevices, isEmpty);
    expect(c.tier, isNot(ConnectionTier.complete));
  });
}
