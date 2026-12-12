import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/generation/level_generator.dart';
import 'package:snap_circuit/game/generation/puzzle_signature.dart';
import 'package:snap_circuit/game/levels/levels.dart';
import 'package:snap_circuit/game/solver/solver.dart';

import 'campaign_spec.dart';

/// Solver budget used while building the campaign.
const SolverLimits buildLimits = SolverLimits(maxNodes: 2000000);

/// Seeds tried per generated level before giving up.
const int maxSeedsPerLevel = 4000;

/// Builds campaign v1 deterministically from [campaignSpec] data.
/// Throws a [StateError] if any level cannot be built or validated.
Campaign buildCampaign({void Function(String)? log}) {
  final levels = <LevelDefinition>[];
  final signatures = <String>{};
  for (var number = 1; number <= campaignLength; number++) {
    final level = number <= handcraftedLevels.length
        ? buildHandcrafted(handcraftedLevels[number - 1])
        : buildGenerated(number, signatures);
    signatures.add(puzzleSignature(level.puzzle, level.solution.board));
    final issues = LevelValidator.validate(level);
    if (issues.isNotEmpty) {
      throw StateError('Level $number invalid: ${issues.join('; ')}');
    }
    levels.add(level);
    log?.call(
      '${level.id} ${level.rows}x${level.cols} ${level.difficulty.name} '
      'cost ${level.solution.cost}'
      '${level.solution.costIsProvenMinimum ? '' : ' (upper bound)'} '
      'budget ${level.moveBudget}',
    );
  }
  return Campaign(id: campaignId, version: campaignVersion, levels: levels);
}

String levelId(int number) => 'c${number.toString().padLeft(3, '0')}';

LevelDefinition buildHandcrafted(HandcraftedLevel spec) {
  final solved = LevelCodec.boardFromRows(spec.solved);
  final tiles = [
    for (final (i, tile) in solved.tiles.indexed)
      tile.copyWith(
        orientation: (tile.orientation - _taps(spec, i, solved.cols)) % 4,
      ),
  ];
  final puzzle = CircuitPuzzle(
    board: Board(rows: solved.rows, cols: solved.cols, tiles: tiles),
    sources: spec.sources,
    receivers: spec.receivers,
  );
  final solvedPuzzle = puzzle.withBoard(solved);
  if (!CircuitAnalyzer.analyze(solvedPuzzle).isSolved) {
    throw StateError('Handcrafted level ${spec.number}: design does not solve');
  }
  final result = CircuitSolver.solve(puzzle, limits: buildLimits);
  if (!result.hasSolution) {
    throw StateError('Handcrafted level ${spec.number}: ${result.status}');
  }
  return _define(
    number: spec.number,
    origin: LevelOrigin.handcrafted,
    difficulty: spec.difficulty,
    puzzle: puzzle,
    solution: result.solution!,
    cost: result.cost!,
    proven: result.costIsProvenMinimum,
    status: result.status,
    nodes: result.nodesExplored,
  );
}

LevelDefinition buildGenerated(int number, Set<String> taken) {
  final band = bandFor(number);
  final params = generatorParamsFor(number);
  final wanted = milestoneLevels.contains(number) ? milestoneCandidates : 1;
  final candidates = <(GeneratedPuzzle, DifficultyMetrics)>[];
  for (var attempt = 0; attempt < maxSeedsPerLevel; attempt++) {
    final seed = number * 100000 + attempt;
    final generated = LevelGenerator.generate(
      params,
      seed,
      limits: buildLimits,
    );
    if (generated == null) continue;
    if (taken.contains(puzzleSignature(generated.puzzle, generated.solution))) {
      continue;
    }
    if (band.requireCross && !_powersCross(generated)) continue;
    candidates.add((
      generated,
      DifficultyMetrics.measure(generated.puzzle, generated.solution),
    ));
    if (candidates.length == wanted) break;
  }
  if (candidates.isEmpty) {
    throw StateError('Level $number: no acceptable seed');
  }
  // Highest score wins; ties go to the earliest seed (deterministic).
  var best = candidates.first;
  for (final candidate in candidates.skip(1)) {
    if (candidate.$2.score > best.$2.score) best = candidate;
  }
  final g = best.$1;
  return _define(
    number: number,
    origin: LevelOrigin.generated,
    difficulty: band.difficulty,
    puzzle: g.puzzle,
    solution: g.solution,
    cost: g.cost,
    proven: g.costIsProvenMinimum,
    seed: g.seed,
    status: g.solverStatus,
    nodes: g.solverNodes,
  );
}

bool _powersCross(GeneratedPuzzle g) {
  final analysis = CircuitAnalyzer.analyze(g.puzzle.withBoard(g.solution));
  return g.solution.positions.any(
    (p) => g.solution.tileAt(p).type == TileType.cross && analysis.isPowered(p),
  );
}

LevelDefinition _define({
  required int number,
  required LevelOrigin origin,
  required Difficulty difficulty,
  required CircuitPuzzle puzzle,
  required Board solution,
  required int cost,
  required bool proven,
  required SolveStatus status,
  required int nodes,
  int? seed,
}) => LevelDefinition(
  id: levelId(number),
  number: number,
  origin: origin,
  seed: seed,
  generatorVersion: seed == null ? null : LevelGenerator.version,
  difficulty: difficulty,
  tutorial: tutorialKeys[number],
  puzzle: puzzle,
  moveBudget: MoveBudgetPolicy.budgetFor(
    cost,
    difficulty,
    costIsProvenMinimum: proven,
  ),
  stars: MoveBudgetPolicy.starsFor(
    cost,
    difficulty,
    costIsProvenMinimum: proven,
  ),
  solution: LevelSolution(
    board: solution,
    cost: cost,
    costIsProvenMinimum: proven,
  ),
  metrics: DifficultyMetrics.measure(puzzle, solution),
  validation: LevelValidationRecord(
    solverVersion: CircuitSolver.version,
    solverStatus: status.name,
    solverNodes: nodes,
  ),
);

int _taps(HandcraftedLevel spec, int cell, int cols) =>
    int.parse(spec.taps[cell ~/ cols][cell % cols]);
