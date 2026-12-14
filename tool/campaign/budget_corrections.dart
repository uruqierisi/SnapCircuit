import 'package:snap_circuit/game/generation/level_generator.dart';
import 'package:snap_circuit/game/generation/puzzle_signature.dart';
import 'package:snap_circuit/game/levels/levels.dart';
import 'package:snap_circuit/game/solver/solver.dart';

import 'campaign_v2_spec.dart';
import 'segment_builder.dart' show v2Limits;

/// Phase 17 P9 (owner decision): budget and stored-solution corrections.
///
/// The Phase 17 difficulty audit re-solved the 137 levels whose stored
/// cost was only an upper bound, with a 1,000,000-node cap. For the 57
/// levels below it proved an optimum cheaper than the stored witness, so
/// their move budget left 10–20 spare moves. The correction keeps each
/// level's id, number, seed, start board, terminals and difficulty class
/// (same puzzle, same topology) and replaces only the stored solution,
/// its cost, the move budget, the star thresholds and the derived
/// metrics, re-derived from the proven optimum by [MoveBudgetPolicy].
///
/// Level number → proven optimal tap count (the audit evidence; the
/// correction re-proves it and refuses to apply a different value).
const Map<int, int> provenOptima = {
  127: 13, 160: 10, 237: 15, 289: 16, 349: 21, 370: 17, 530: 17, //
  590: 19, 630: 22, 659: 14, 780: 15, 949: 9, 960: 17, 1326: 21,
  1647: 25, 1668: 13, 2060: 7, 2097: 22, 2398: 20, 2400: 15, 2559: 24,
  2690: 23, 2838: 10, 3700: 18, 3790: 20, 3849: 21, 3920: 21, 4120: 8,
  4159: 20, 4587: 7, 4660: 26, 4907: 12, 4989: 10, 4999: 19, 5380: 12,
  5607: 19, 5747: 12, 6176: 13, 6196: 13, 6217: 6, 6240: 27, 6529: 17,
  6577: 12, 7110: 20, 7249: 12, 7569: 19, 8000: 29, 8027: 19, 8039: 25,
  8138: 20, 8289: 16, 8329: 30, 8899: 16, 8976: 16, 9229: 14, 9418: 12,
  9709: 8,
};

/// Node cap of the proof (the audit probe's cap).
const SolverLimits correctionLimits = SolverLimits(maxNodes: 1000000);

/// Content version of a segment that holds at least one corrected level.
const int correctedSegmentVersion = 3;

/// Whether level [number] carries a P9 correction.
bool isBudgetCorrected(int number) => provenOptima.containsKey(number);

/// Segment content version: [correctedSegmentVersion] when any of its
/// levels is corrected, otherwise [campaignV2Version].
int segmentVersionFor(int segment) {
  final first = (segment - 1) * 100 + 1;
  for (var n = first; n < first + 100; n++) {
    if (isBudgetCorrected(n)) return correctedSegmentVersion;
  }
  return campaignV2Version;
}

/// Applies the P9 correction to [level] when it is listed; otherwise
/// returns it unchanged. Deterministic. Throws a [StateError] when the
/// solver does not re-prove exactly the listed optimum (never ships a
/// guess).
LevelDefinition correctBudget(LevelDefinition level) {
  final expected = provenOptima[level.number];
  if (expected == null) return level;
  final result = CircuitSolver.solve(level.puzzle, limits: correctionLimits);
  final board = result.solution;
  if (result.status != SolveStatus.optimal ||
      board == null ||
      result.cost != expected) {
    throw StateError(
      'Level ${level.number}: expected a proven optimum of $expected, '
      'solver says $result',
    );
  }
  return LevelDefinition(
    id: level.id,
    number: level.number,
    origin: level.origin,
    seed: level.seed,
    generatorVersion: level.generatorVersion,
    difficulty: level.difficulty,
    tutorial: level.tutorial,
    disabledBoosters: level.disabledBoosters,
    puzzle: level.puzzle,
    moveBudget: MoveBudgetPolicy.budgetFor(
      expected,
      level.difficulty,
      costIsProvenMinimum: true,
    ),
    stars: MoveBudgetPolicy.starsFor(
      expected,
      level.difficulty,
      costIsProvenMinimum: true,
    ),
    solution: LevelSolution(
      board: board,
      cost: expected,
      costIsProvenMinimum: true,
    ),
    metrics: DifficultyMetrics.measure(level.puzzle, board),
    validation: LevelValidationRecord(
      solverVersion: CircuitSolver.version,
      solverStatus: result.status.name,
      solverNodes: result.nodesExplored,
    ),
  );
}

/// Fingerprint the generator recorded for [level] when it was built: for
/// a corrected level, that of its original witness (rebuilt from its seed),
/// so later segments are generated exactly as before the correction.
String generationFingerprint(LevelDefinition level) {
  final seed = level.seed;
  if (!isBudgetCorrected(level.number) || seed == null) {
    return topologyFingerprint(level.puzzle, level.solution.board);
  }
  final variant = (seed % 100000) ~/ 10000;
  final params = paramsChain(profileFor(level.number))[variant];
  final g = LevelGenerator.generate(params, seed, limits: v2Limits);
  if (g == null) {
    throw StateError('Level ${level.number}: seed $seed no longer builds');
  }
  return topologyFingerprint(g.puzzle, g.solution);
}
