import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/levels/difficulty_metrics.dart';
import 'package:snap_circuit/game/levels/level_definition.dart';
import 'package:snap_circuit/game/solver/solver.dart';

/// Why a level failed validation.
enum LevelIssueCode {
  solutionShapeMismatch,
  solutionDoesNotSolve,
  solutionCostMismatch,
  startAlreadySolved,
  budgetBelowSolution,
  starsOutOfOrder,
  threeStarsUnreachable,
  metricsMismatch,
  originMetadataMismatch,
  unprovenMinimum,
  duplicateId,
  numberingGap,
}

/// One validation failure of a level.
final class LevelIssue {
  const LevelIssue(this.levelId, this.code, this.detail);

  final String levelId;
  final LevelIssueCode code;
  final String detail;

  @override
  String toString() => '$levelId: ${code.name} ($detail)';
}

/// Checks a level against its own stored witness, without searching
/// (GDD §16.3). Fast enough to run on every load in debug and in tests.
abstract final class LevelValidator {
  static List<LevelIssue> validate(LevelDefinition level) {
    final issues = <LevelIssue>[];
    void add(LevelIssueCode code, String detail) =>
        issues.add(LevelIssue(level.id, code, detail));

    final start = level.puzzle;
    final witness = level.solution;
    int? cost;
    try {
      cost = rotationCost(start.board, witness.board);
    } on ArgumentError catch (e) {
      add(LevelIssueCode.solutionShapeMismatch, '${e.message}');
    }
    if (cost != null) {
      if (!CircuitAnalyzer.analyze(start.withBoard(witness.board)).isSolved) {
        add(
          LevelIssueCode.solutionDoesNotSolve,
          'witness leaves receivers off',
        );
      }
      if (cost != witness.cost) {
        add(
          LevelIssueCode.solutionCostMismatch,
          'stored ${witness.cost}, recomputed $cost',
        );
      }
      final measured = DifficultyMetrics.measure(start, witness.board);
      if (measured != level.metrics) {
        add(LevelIssueCode.metricsMismatch, 'stored metrics are stale');
      }
    }
    if (CircuitAnalyzer.analyze(start).isSolved) {
      add(LevelIssueCode.startAlreadySolved, 'start powers every receiver');
    }
    if (level.moveBudget < witness.cost) {
      add(
        LevelIssueCode.budgetBelowSolution,
        'budget ${level.moveBudget} < verified ${witness.cost}',
      );
    }
    final stars = level.stars;
    if (stars.three > stars.two || stars.two > level.moveBudget) {
      add(LevelIssueCode.starsOutOfOrder, '$stars, budget ${level.moveBudget}');
    }
    if (stars.three < witness.cost) {
      add(
        LevelIssueCode.threeStarsUnreachable,
        '3★ needs ≤ ${stars.three} but verified cost is ${witness.cost}',
      );
    }
    if (witness.costIsProvenMinimum &&
        level.validation.solverStatus != SolveStatus.optimal.name) {
      add(
        LevelIssueCode.unprovenMinimum,
        'cost marked proven but solver status is '
        '${level.validation.solverStatus}',
      );
    }
    final hasSeed = level.seed != null;
    final hasVersion = level.generatorVersion != null;
    final consistent = level.origin == LevelOrigin.generated
        ? hasSeed && hasVersion
        : !hasSeed && !hasVersion;
    if (!consistent) {
      add(
        LevelIssueCode.originMetadataMismatch,
        'generated levels need seed and generatorVersion, others neither',
      );
    }
    return issues;
  }

  /// Validates every level plus campaign-wide rules: unique ids and
  /// numbering 1..n in order.
  static List<LevelIssue> validateAll(List<LevelDefinition> levels) {
    final issues = <LevelIssue>[];
    final ids = <String>{};
    for (final (index, level) in levels.indexed) {
      issues.addAll(validate(level));
      if (!ids.add(level.id)) {
        issues.add(
          LevelIssue(level.id, LevelIssueCode.duplicateId, 'repeated'),
        );
      }
      if (level.number != index + 1) {
        issues.add(
          LevelIssue(
            level.id,
            LevelIssueCode.numberingGap,
            'number ${level.number} at position ${index + 1}',
          ),
        );
      }
    }
    return issues;
  }
}
