import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/levels/levels.dart';
import 'package:snap_circuit/game/solver/solver.dart';

import '../../tool/difficulty/anomalies.dart';
import '../../tool/difficulty/level_audit.dart';
import '../../tool/difficulty/repetition.dart';
import '../../tool/difficulty/stats.dart';
import '../game/levels/level_fixtures.dart';

/// 2x3 puzzle: a straight line on row 0 from a west source to an east
/// receiver; row 1 holds an unpowered corner, a locked tee and an empty.
CircuitPuzzle _puzzle() => CircuitPuzzle(
  board: LevelCodec.boardFromRows(const ['S0 S0 S1', 'C0 T0L E0']),
  sources: const [
    PowerSource(
      id: 's1',
      anchor: TerminalAnchor(GridPosition(0, 0), Direction.west),
    ),
  ],
  receivers: const [
    Receiver(
      id: 'r1',
      kind: DeviceKind.lamp,
      anchor: TerminalAnchor(GridPosition(0, 2), Direction.east),
    ),
  ],
);

final Board _solution = LevelCodec.boardFromRows(const [
  'S1 S1 S1',
  'C0 T0L E0',
]);

LevelAudit _audit(int number, {int size = 4, int receivers = 2, int s = 4}) =>
    LevelAudit(
      number: number,
      size: size,
      tiles: TileCounts(
        straights: s,
        corners: 3,
        tees: 1,
        crosses: 0,
        empties: 0,
        locked: 1,
      ),
      sources: 1,
      receivers: receivers,
      channels: 1,
      cost: 6,
      costProven: true,
      solverStatus: 'optimal',
      solverNodes: 10,
      budget: 9,
      tilesToTurn: 4,
      poweredTiles: 6,
      poweredJunctions: 1,
      searchBits: 10,
      circuitBits: 6,
      score: 30,
    );

void main() {
  group('pure level metrics', () {
    test('counts tile types, locks and branching', () {
      final counts = TileCounts.of(_puzzle().board);
      expect(counts.vector, [3, 1, 1, 0, 1, 1]);
      expect(counts.circuitTiles, 5);
      expect(counts.nonStraight, 2);
      expect(counts.branching, 1);
    });

    test('search bits skip locked, empty and cross tiles', () {
      // Three straights (1 bit each) + one corner (2 bits).
      expect(searchBitsOf(_puzzle().board), closeTo(5, 1e-9));
    });

    test('circuit bits only count tiles powered in the solution', () {
      expect(circuitBitsOf(_puzzle(), _solution), closeTo(3, 1e-9));
    });

    test('tiles to turn counts tiles whose ports change', () {
      expect(tilesToTurnOf(_puzzle().board, _solution), 2);
      expect(rotationCost(_puzzle().board, _solution), 2);
    });

    test('audits a real level from its stored data', () {
      final level = sampleLevel();
      final audit = LevelAudit.of(level);
      expect(audit.cost, level.solution.cost);
      expect(audit.budget, level.moveBudget);
      expect(audit.slack, level.moveBudget - level.solution.cost);
      expect(audit.pressure, level.solution.cost / level.moveBudget);
      expect(audit.score, level.metrics.score);
      expect(audit.receivers, level.metrics.receivers);
      expect(audit.circuitBits, lessThanOrEqualTo(audit.searchBits));
      expect(audit.budgetExhausted, isFalse);
    });
  });

  group('stats', () {
    test('summarises a sample', () {
      final d = Dist.of([for (var i = 1; i <= 10; i++) i]);
      expect(d.mean, 5.5);
      expect(d.median, 5.5);
      expect(d.p90, closeTo(9.1, 1e-9));
      expect(Dist.of(const []).n, 0);
    });

    test('slope and correlation of a straight line', () {
      final xs = <double>[1, 2, 3, 4];
      expect(slope(xs, <double>[2, 4, 6, 8]), closeTo(2, 1e-9));
      expect(correlation(xs, <double>[8, 6, 4, 2]), closeTo(-1, 1e-9));
      expect(correlation(xs, <double>[1, 1, 1, 1]), 0);
    });
  });

  group('anomalies', () {
    test('finds a spike against its neighbourhood median', () {
      final spikes = neighbourhoodSpikes([1, 1, 1, 10, 1, 1, 1]);
      expect(spikes.map((s) => s.index), [3]);
      expect(spikes.single.ratio, 10);
    });

    test('wave-adjusted spikes compare within a group only', () {
      // Even indices are a hard slot (10s), odd a relaxed slot (2s).
      final values = <double>[10, 2, 10, 2, 10, 2, 30, 2];
      final spikes = groupSpikes(values, (i) => i.isEven);
      expect(spikes.map((s) => s.index), [6]);
    });

    test('finds a plateau of at least five flat values', () {
      final runs = plateaus([10, 10.2, 9.9, 10.1, 10.4, 20, 21]);
      expect(runs, hasLength(1));
      expect((runs.single.from, runs.single.to), (0, 4));
    });
  });

  group('repetition', () {
    test('counts repeated neighbours and near-duplicates', () {
      final levels = [
        _audit(101),
        _audit(102),
        _audit(103, s: 6),
        _audit(104, size: 5),
      ];
      final r = measureRepetition(levels);
      expect(r.sameSizeNext, 2);
      expect(r.sameShapeNext, 2);
      expect(r.sameSignatureNext, 1);
      expect(r.longestSameShapeRun, 3);
      // 101~102 (identical), 101~103 and 102~103 (2 straights apart).
      expect(r.nearDuplicatePairs, 3);
      expect(r.sectorPairs, 6);
      expect(r.distinctShapesPerSector, [2]);
    });

    test('L1 distance and near-duplicate rule', () {
      expect(l1([1, 2, 3], [2, 2, 1]), 3);
      expect(nearDuplicate(_audit(1), _audit(2, s: 7)), isFalse);
      expect(nearDuplicate(_audit(1), _audit(2, receivers: 3)), isFalse);
    });
  });
}
