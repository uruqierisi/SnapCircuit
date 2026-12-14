import 'dart:convert';
import 'dart:io';

import 'package:snap_circuit/game/generation/level_generator.dart';
import 'package:snap_circuit/game/generation/puzzle_signature.dart';
import 'package:snap_circuit/game/levels/campaign_segment.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/levels/levels.dart';
import 'package:snap_circuit/game/solver/solver.dart';

import 'budget_corrections.dart';
import 'campaign_v2_spec.dart';

/// Solver budget per candidate for v2. When it runs out, the generator's
/// verified witness is the stored solution and its cost an upper bound
/// (never a proof of anything else).
const SolverLimits v2Limits = SolverLimits(maxNodes: 250000);

/// Seeds tried per parameter variant before relaxing to the next one.
const int seedsPerVariant = 1500;

/// Where per-segment generation records (seeds, rejections, timings) are
/// kept: the resumable checkpoints of the v2 pipeline.
const String checkpointDir = 'tool/campaign/checkpoints';

const String v1Path = 'assets/levels/campaign_v1.json';

/// Generation record of one level.
final class LevelBuildRecord {
  const LevelBuildRecord({
    required this.number,
    required this.seed,
    required this.variant,
    required this.attempts,
    required this.rejectedNull,
    required this.rejectedDuplicate,
    required this.micros,
  });

  final int number;
  final int seed;

  /// Index in [paramsChain] (0 = the wanted parameters).
  final int variant;
  final int attempts;

  /// Seeds that produced no acceptable puzzle (shape, cost window,
  /// already solved, or no verified solution).
  final int rejectedNull;

  /// Acceptable puzzles dropped as duplicates or near-duplicates.
  final int rejectedDuplicate;
  final int micros;

  Map<String, Object> toJson() => {
    'n': number,
    'seed': seed,
    'variant': variant,
    'attempts': attempts,
    'rejectedNull': rejectedNull,
    'rejectedDuplicate': rejectedDuplicate,
    'ms': micros ~/ 1000,
  };
}

/// Builds generated level [number] whose fingerprint is not in [taken].
/// Deterministic for the same [taken] set. Throws a [StateError] when no
/// variant yields an acceptable, unique puzzle (never ships a guess).
(LevelDefinition, LevelBuildRecord) buildV2Level(
  int number,
  Set<String> taken,
) {
  final watch = Stopwatch()..start();
  final profile = profileFor(number);
  final chain = paramsChain(profile);
  var attempts = 0;
  var nulls = 0;
  var duplicates = 0;
  for (final (variant, params) in chain.indexed) {
    final candidates = <(GeneratedPuzzle, DifficultyMetrics, String)>[];
    for (var i = 0; i < seedsPerVariant; i++) {
      final seed = number * 100000 + variant * 10000 + i;
      attempts++;
      final g = LevelGenerator.generate(params, seed, limits: v2Limits);
      if (g == null) {
        nulls++;
        continue;
      }
      final print = topologyFingerprint(g.puzzle, g.solution);
      if (taken.contains(print) || candidates.any((c) => c.$3 == print)) {
        duplicates++;
        continue;
      }
      candidates.add((
        g,
        DifficultyMetrics.measure(g.puzzle, g.solution),
        print,
      ));
      if (candidates.length == profile.candidates) break;
    }
    if (candidates.isEmpty) continue;
    var best = candidates.first;
    for (final c in candidates.skip(1)) {
      if (c.$2.score > best.$2.score) best = c;
    }
    final level = defineV2(number, profile.difficulty, best.$1);
    final issues = LevelValidator.validate(level);
    if (issues.isNotEmpty) {
      throw StateError('Level $number invalid: ${issues.join('; ')}');
    }
    return (
      level,
      LevelBuildRecord(
        number: number,
        seed: best.$1.seed,
        variant: variant,
        attempts: attempts,
        rejectedNull: nulls,
        rejectedDuplicate: duplicates,
        micros: watch.elapsedMicroseconds,
      ),
    );
  }
  throw StateError('Level $number: no acceptable unique puzzle');
}

LevelDefinition defineV2(int number, Difficulty difficulty, GeneratedPuzzle g) {
  final proven = g.costIsProvenMinimum;
  return LevelDefinition(
    id: CampaignStructure.levelId(number),
    number: number,
    origin: LevelOrigin.generated,
    seed: g.seed,
    generatorVersion: LevelGenerator.version,
    difficulty: difficulty,
    puzzle: g.puzzle,
    moveBudget: MoveBudgetPolicy.budgetFor(
      g.cost,
      difficulty,
      costIsProvenMinimum: proven,
    ),
    stars: MoveBudgetPolicy.starsFor(
      g.cost,
      difficulty,
      costIsProvenMinimum: proven,
    ),
    solution: LevelSolution(
      board: g.solution,
      cost: g.cost,
      costIsProvenMinimum: proven,
    ),
    metrics: DifficultyMetrics.measure(g.puzzle, g.solution),
    validation: LevelValidationRecord(
      solverVersion: CircuitSolver.version,
      solverStatus: g.solverStatus.name,
      solverNodes: g.solverNodes,
    ),
  );
}

/// Builds segment [segment] (≥ 2) against [taken]; adds its fingerprints
/// to [taken].
(CampaignSegment, List<LevelBuildRecord>) buildSegment(
  int segment,
  Set<String> taken, {
  void Function(String)? log,
}) {
  final levels = <LevelDefinition>[];
  final records = <LevelBuildRecord>[];
  final first = CampaignStructure.firstOfSegment(segment);
  for (var n = first; n < first + CampaignStructure.segmentSize; n++) {
    final (generated, record) = buildV2Level(n, taken);
    // Later levels must not repeat the level as generated; a P9
    // correction then replaces only its solution, budget and stars.
    taken.add(topologyFingerprint(generated.puzzle, generated.solution.board));
    final level = correctBudget(generated);
    levels.add(level);
    records.add(record);
    log?.call(
      '${level.id} ${level.rows}x${level.cols} ${level.difficulty.name} '
      'r${level.metrics.receivers} ch${level.metrics.channels} '
      'cost ${level.solution.cost} v${record.variant} '
      'seeds ${record.attempts} ${record.micros ~/ 1000} ms',
    );
  }
  return (
    CampaignSegment(
      segment: segment,
      version: segmentVersionFor(segment),
      levels: levels,
    ),
    records,
  );
}

/// Fingerprints of campaign v1 and of every existing segment before
/// [segment]: what a new segment must not repeat.
Set<String> takenBefore(int segment) {
  final taken = <String>{};
  final v1 = Campaign.parse(File(v1Path).readAsStringSync());
  for (final l in v1.levels) {
    taken.add(topologyFingerprint(l.puzzle, l.solution.board));
  }
  for (var s = 2; s < segment; s++) {
    for (final l in readSegment(s).levels) {
      taken.add(generationFingerprint(l));
    }
  }
  return taken;
}

CampaignSegment readSegment(int segment) => CampaignSegment.parse(
  File(CampaignSegment.assetPath(segment)).readAsStringSync(),
  segment: segment,
);

bool segmentExists(int segment) =>
    File(CampaignSegment.assetPath(segment)).existsSync();

String checkpointPath(int segment) =>
    '$checkpointDir/seg_${segment.toString().padLeft(3, '0')}.json';

void writeCheckpoint(int segment, List<LevelBuildRecord> records, int micros) {
  File(checkpointPath(segment))
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(
      '${const JsonEncoder.withIndent(' ').convert({
        'segment': segment,
        'version': campaignV2Version,
        'generatorVersion': LevelGenerator.version,
        'solverVersion': CircuitSolver.version,
        'seconds': micros ~/ 1000000,
        'levels': [for (final r in records) r.toJson()],
      })}\n',
    );
}
