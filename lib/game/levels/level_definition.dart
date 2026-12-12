import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/levels/difficulty.dart';
import 'package:snap_circuit/game/levels/difficulty_metrics.dart';
import 'package:snap_circuit/game/levels/star_thresholds.dart';

/// How a level was created (GDD §9 hybrid creation).
enum LevelOrigin {
  handcrafted,
  generated;

  static LevelOrigin fromName(String name) {
    for (final origin in values) {
      if (origin.name == name) return origin;
    }
    throw FormatException('Unknown level origin', name);
  }
}

/// A verified solution witness for a level's start board.
final class LevelSolution {
  const LevelSolution({
    required this.board,
    required this.cost,
    required this.costIsProvenMinimum,
  });

  /// Orientations that power every required receiver.
  final Board board;

  /// Taps from the start board to [board].
  final int cost;

  /// True only when the solver proved no cheaper solution exists; otherwise
  /// [cost] is an upper bound.
  final bool costIsProvenMinimum;
}

/// How the level was checked when it was created.
final class LevelValidationRecord {
  const LevelValidationRecord({
    required this.solverVersion,
    required this.solverStatus,
    required this.solverNodes,
  });

  final int solverVersion;

  /// `SolveStatus` name reported for the start board.
  final String solverStatus;
  final int solverNodes;
}

/// One playable level: start puzzle, rules metadata and verified solution
/// (GDD §9 level file fields, TDD §3).
final class LevelDefinition {
  LevelDefinition({
    required this.id,
    required this.number,
    required this.origin,
    required this.difficulty,
    required this.puzzle,
    required this.moveBudget,
    required this.stars,
    required this.solution,
    required this.metrics,
    required this.validation,
    this.seed,
    this.generatorVersion,
    this.tutorial,
    Set<BoosterType> disabledBoosters = const {},
  }) : disabledBoosters = Set.unmodifiable(disabledBoosters);

  /// Stable identifier, e.g. `c001`. Saves refer to levels by this id.
  final String id;

  /// 1-based position in its campaign.
  final int number;
  final LevelOrigin origin;
  final Difficulty difficulty;

  /// Generator seed and version for generated levels, null otherwise.
  final int? seed;
  final int? generatorVersion;

  /// Key of the contextual tutorial shown on this level, if any.
  final String? tutorial;

  /// The starting puzzle (scrambled orientations).
  final CircuitPuzzle puzzle;

  /// Normal moves available for one attempt.
  final int moveBudget;
  final StarThresholds stars;
  final LevelSolution solution;
  final DifficultyMetrics metrics;
  final LevelValidationRecord validation;

  /// Boosters switched off for this level (on top of unlock rules).
  final Set<BoosterType> disabledBoosters;

  int get rows => puzzle.board.rows;
  int get cols => puzzle.board.cols;

  @override
  String toString() =>
      'LevelDefinition($id #$number ${rows}x$cols ${difficulty.name})';
}
