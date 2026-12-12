import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/levels/levels.dart';

import '../../../tool/campaign/campaign_builder.dart';
import '../../../tool/campaign/campaign_spec.dart';

/// A valid handcrafted level (number [number], 1–10) built by the real
/// campaign builder.
LevelDefinition sampleLevel([int number = 8]) =>
    buildHandcrafted(handcraftedLevels[number - 1]);

/// [base] with selected fields replaced (test-only copy helper).
LevelDefinition relevel(
  LevelDefinition base, {
  String? id,
  int? number,
  LevelOrigin? origin,
  int? seed,
  int? generatorVersion,
  CircuitPuzzle? puzzle,
  int? moveBudget,
  StarThresholds? stars,
  LevelSolution? solution,
  DifficultyMetrics? metrics,
  Set<BoosterType>? disabledBoosters,
}) => LevelDefinition(
  id: id ?? base.id,
  number: number ?? base.number,
  origin: origin ?? base.origin,
  seed: seed ?? base.seed,
  generatorVersion: generatorVersion ?? base.generatorVersion,
  difficulty: base.difficulty,
  tutorial: base.tutorial,
  puzzle: puzzle ?? base.puzzle,
  moveBudget: moveBudget ?? base.moveBudget,
  stars: stars ?? base.stars,
  solution: solution ?? base.solution,
  metrics: metrics ?? base.metrics,
  validation: base.validation,
  disabledBoosters: disabledBoosters ?? base.disabledBoosters,
);

/// A JSON copy of [level] that tests can corrupt.
Map<String, Object?> levelJson([LevelDefinition? level]) =>
    LevelCodec.encode(level ?? sampleLevel());
