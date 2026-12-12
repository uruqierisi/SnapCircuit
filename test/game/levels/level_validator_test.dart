import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/levels/levels.dart';

import 'level_fixtures.dart';

void main() {
  final base = sampleLevel();

  Set<LevelIssueCode> codes(LevelDefinition level) => {
    for (final issue in LevelValidator.validate(level)) issue.code,
  };

  LevelSolution witness(Board board, int cost, {bool proven = true}) =>
      LevelSolution(board: board, cost: cost, costIsProvenMinimum: proven);

  test('a built level is valid', () {
    expect(LevelValidator.validate(base), isEmpty);
  });

  test('a witness that changes a locked tile or tile type is rejected', () {
    final start = base.puzzle.board;
    final cell = start.positions.first;
    final locked = base.puzzle.withBoard(
      start.withTile(cell, start.tileAt(cell).copyWith(locked: true)),
    );
    final relocked = relevel(base, puzzle: locked);
    expect(codes(relocked), contains(LevelIssueCode.solutionShapeMismatch));

    final retyped = base.solution.board.withTile(cell, Tile(TileType.cross));
    expect(
      codes(relevel(base, solution: witness(retyped, base.solution.cost))),
      contains(LevelIssueCode.solutionShapeMismatch),
    );
  });

  test('a witness that does not solve is rejected', () {
    final level = relevel(
      base,
      solution: witness(base.puzzle.board, 0),
      stars: const StarThresholds(three: 0, two: 0),
    );
    expect(codes(level), contains(LevelIssueCode.solutionDoesNotSolve));
  });

  test('a stored cost that disagrees with the witness is rejected', () {
    final level = relevel(
      base,
      solution: witness(base.solution.board, base.solution.cost - 1),
    );
    expect(codes(level), contains(LevelIssueCode.solutionCostMismatch));
  });

  test('a start that is already solved is rejected', () {
    final level = relevel(
      base,
      puzzle: base.puzzle.withBoard(base.solution.board),
      solution: witness(base.solution.board, 0),
    );
    expect(codes(level), contains(LevelIssueCode.startAlreadySolved));
  });

  test('a budget below the verified cost is rejected', () {
    final cost = base.solution.cost;
    final level = relevel(
      base,
      moveBudget: cost - 1,
      stars: StarThresholds(three: cost - 1, two: cost - 1),
    );
    expect(
      codes(level),
      containsAll([
        LevelIssueCode.budgetBelowSolution,
        LevelIssueCode.threeStarsUnreachable,
      ]),
    );
  });

  test('star thresholds must be ordered within the budget', () {
    final cost = base.solution.cost;
    expect(
      codes(
        relevel(
          base,
          stars: StarThresholds(three: cost + 3, two: cost + 1),
        ),
      ),
      contains(LevelIssueCode.starsOutOfOrder),
    );
    expect(
      codes(
        relevel(
          base,
          stars: StarThresholds(three: cost, two: base.moveBudget + 1),
        ),
      ),
      contains(LevelIssueCode.starsOutOfOrder),
    );
  });

  test('stale metrics are rejected', () {
    final m = base.metrics;
    final stale = DifficultyMetrics(
      solutionCost: m.solutionCost,
      rotatableTiles: m.rotatableTiles,
      misorientedCircuitTiles: m.misorientedCircuitTiles,
      circuitTiles: m.circuitTiles,
      junctions: m.junctions + 1,
      lockedTiles: m.lockedTiles,
      emptyCells: m.emptyCells,
      receivers: m.receivers,
      channels: m.channels,
    );
    expect(stale, isNot(m));
    final remeasured = DifficultyMetrics.measure(
      base.puzzle,
      base.solution.board,
    );
    expect(remeasured, m);
    expect(remeasured.hashCode, m.hashCode);
    expect(
      codes(relevel(base, metrics: stale)),
      contains(LevelIssueCode.metricsMismatch),
    );
  });

  test('generator metadata must match the origin', () {
    expect(
      codes(relevel(base, origin: LevelOrigin.generated)),
      contains(LevelIssueCode.originMetadataMismatch),
    );
    expect(
      codes(relevel(base, seed: 4)),
      contains(LevelIssueCode.originMetadataMismatch),
    );
    expect(
      codes(
        relevel(
          base,
          origin: LevelOrigin.generated,
          seed: 4,
          generatorVersion: 1,
        ),
      ),
      isEmpty,
    );
  });

  test('a proven minimum needs an optimal solver record', () {
    final level = LevelDefinition(
      id: base.id,
      number: base.number,
      origin: base.origin,
      difficulty: base.difficulty,
      tutorial: base.tutorial,
      puzzle: base.puzzle,
      moveBudget: base.moveBudget,
      stars: base.stars,
      solution: base.solution,
      metrics: base.metrics,
      validation: const LevelValidationRecord(
        solverVersion: 1,
        solverStatus: 'feasible',
        solverNodes: 9,
      ),
    );
    expect(codes(level), {LevelIssueCode.unprovenMinimum});
  });

  group('validateAll', () {
    test('accepts ids unique and numbered from one', () {
      final levels = [
        sampleLevel(1),
        relevel(sampleLevel(2), id: 'c002', number: 2),
      ];
      expect(LevelValidator.validateAll(levels), isEmpty);
    });

    test('reports duplicate ids and numbering gaps', () {
      final issues = LevelValidator.validateAll([
        sampleLevel(1),
        relevel(sampleLevel(2), id: 'c001', number: 3),
      ]);
      expect(
        issues.map((i) => i.code),
        containsAll([LevelIssueCode.duplicateId, LevelIssueCode.numberingGap]),
      );
      expect(issues.first.toString(), contains('c001'));
    });
  });
}
