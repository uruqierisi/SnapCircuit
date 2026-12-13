import 'package:snap_circuit/game/generation/generator_params.dart';
import 'package:snap_circuit/game/generation/level_generator.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/levels/difficulty.dart';
import 'package:snap_circuit/game/levels/difficulty_metrics.dart';
import 'package:snap_circuit/game/levels/level_definition.dart';
import 'package:snap_circuit/game/levels/move_budget_policy.dart';
import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/game/solver/solver.dart';

/// Where a day's challenge came from.
enum DailySource {
  /// Generated for the date and verified by the solver.
  generated,

  /// No acceptable generation in [DailyChallenge.attempts] seeds: a
  /// validated campaign level picked deterministically for the date.
  fallback,
}

/// One day's challenge.
final class DailyPuzzle {
  const DailyPuzzle({
    required this.day,
    required this.level,
    required this.source,
  });

  /// The local day number ([LocalDay]).
  final int day;
  final LevelDefinition level;
  final DailySource source;
}

/// The daily challenge (GDD §14, Phase 9, D-061): one deterministic puzzle
/// per local date from a date seed and the versioned generator, verified
/// by the solver, offline, and separate from campaign progress. Every
/// device builds the same puzzle for the same date.
abstract final class DailyChallenge {
  /// Bumped whenever the puzzle for a date changes (with the generator's
  /// own version folded into the seed).
  static const int version = 1;

  /// Seeds tried before falling back to the campaign pool.
  static const int attempts = 8;

  /// Solver budget per generated candidate: enough to prove the cost of
  /// these board sizes, small enough to run in a background isolate.
  static const SolverLimits limits = SolverLimits(maxNodes: 60000);

  /// Campaign levels the fallback picks from (validated by the campaign
  /// pipeline; mid-campaign, so the puzzle is a real challenge).
  static const int fallbackFirst = 21;
  static const int fallbackLast = 80;

  /// Shape of the day's puzzle: easier early in the week, the hardest on
  /// Sunday. Parameters follow campaign bands that generate reliably.
  static (GeneratorParams, Difficulty) shapeFor(int day) =>
      switch (LocalDay.weekday(day)) {
        0 || 1 => (
          const GeneratorParams(
            rows: 5,
            cols: 5,
            receivers: 2,
            allowCross: true,
            lockedTiles: 2,
            emptyCells: 1,
            minCost: 9,
            maxCost: 16,
          ),
          Difficulty.medium,
        ),
        2 || 3 => (
          const GeneratorParams(
            rows: 5,
            cols: 5,
            receivers: 3,
            channels: 2,
            allowCross: true,
            lockedTiles: 2,
            emptyCells: 2,
            minCost: 10,
            maxCost: 18,
          ),
          Difficulty.hard,
        ),
        4 || 5 => (
          const GeneratorParams(
            rows: 6,
            cols: 6,
            receivers: 3,
            allowCross: true,
            lockedTiles: 3,
            emptyCells: 3,
            minCost: 14,
            maxCost: 24,
          ),
          Difficulty.hard,
        ),
        _ => (
          const GeneratorParams(
            rows: 6,
            cols: 6,
            receivers: 4,
            channels: 2,
            allowCross: true,
            lockedTiles: 3,
            emptyCells: 3,
            minCost: 16,
            maxCost: 28,
          ),
          Difficulty.advanced,
        ),
      };

  /// The seed for [day]'s [attempt]-th candidate.
  static int seedFor(int day, int attempt) {
    var h = 0x5C0DA11 ^ (version * 0x9E3779B1) ^ LevelGenerator.version;
    for (final v in [day, attempt]) {
      h = (h ^ v) * 0x01000193 & 0x7FFFFFFF;
      h ^= h >> 15;
    }
    return h & 0x7FFFFFFF;
  }

  /// The level id for [day]; never collides with campaign ids (`c001`…).
  static String idFor(int day) => DailyIds.of(day);

  /// Builds [day]'s challenge. Pure and deterministic; may take a moment
  /// on a phone, so the app runs it in a background isolate.
  static DailyPuzzle build(int day, Campaign campaign) {
    final (params, difficulty) = shapeFor(day);
    for (var attempt = 0; attempt < attempts; attempt++) {
      final seed = seedFor(day, attempt);
      final g = LevelGenerator.generate(params, seed, limits: limits);
      if (g == null || g.solverStatus == SolveStatus.unknown) continue;
      return DailyPuzzle(
        day: day,
        source: DailySource.generated,
        level: LevelDefinition(
          id: idFor(day),
          number: 0,
          origin: LevelOrigin.generated,
          seed: seed,
          generatorVersion: LevelGenerator.version,
          difficulty: difficulty,
          puzzle: g.puzzle,
          moveBudget: MoveBudgetPolicy.budgetFor(
            g.cost,
            difficulty,
            costIsProvenMinimum: g.costIsProvenMinimum,
          ),
          stars: MoveBudgetPolicy.starsFor(
            g.cost,
            difficulty,
            costIsProvenMinimum: g.costIsProvenMinimum,
          ),
          solution: LevelSolution(
            board: g.solution,
            cost: g.cost,
            costIsProvenMinimum: g.costIsProvenMinimum,
          ),
          metrics: DifficultyMetrics.measure(g.puzzle, g.solution),
          validation: LevelValidationRecord(
            solverVersion: CircuitSolver.version,
            solverStatus: g.solverStatus.name,
            solverNodes: g.solverNodes,
          ),
        ),
      );
    }
    return fallback(day, campaign);
  }

  /// The validated campaign level standing in for [day].
  static DailyPuzzle fallback(int day, Campaign campaign) {
    // Segment 1 is always in memory, so the pool never depends on which
    // other segments happen to be loaded (deterministic per day).
    final pool = [
      for (var n = fallbackFirst; n <= fallbackLast; n++) ?campaign.byNumber(n),
    ];
    final first = [
      for (var n = 1; n <= CampaignStructure.segmentSize; n++)
        ?campaign.byNumber(n),
    ];
    final source = pool.isEmpty
        ? first[day % first.length]
        : pool[day % pool.length];
    return DailyPuzzle(
      day: day,
      source: DailySource.fallback,
      level: LevelDefinition(
        id: idFor(day),
        number: 0,
        origin: source.origin,
        seed: source.seed,
        generatorVersion: source.generatorVersion,
        difficulty: source.difficulty,
        puzzle: source.puzzle,
        moveBudget: source.moveBudget,
        stars: source.stars,
        solution: source.solution,
        metrics: source.metrics,
        validation: source.validation,
      ),
    );
  }
}
