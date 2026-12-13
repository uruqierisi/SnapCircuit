import 'package:snap_circuit/game/boosters/booster_planner.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/generation/seeded_random.dart';
import 'package:snap_circuit/game/levels/levels.dart';
import 'package:snap_circuit/game/solver/solver.dart';

import 'campaign_v2_spec.dart';
import 'segment_builder.dart' show v2Limits;

/// Independent result of checking one level (beyond the schema and
/// witness checks [CampaignSegment.parse] already ran).
final class V2Check {
  const V2Check({
    required this.level,
    required this.status,
    required this.solverCost,
    required this.solverMicros,
    required this.hintMicros,
    required this.failures,
  });

  final LevelDefinition level;
  final SolveStatus status;
  final int? solverCost;
  final int solverMicros;

  /// Interactive-budget solve of a player-modified state (hint latency).
  final int hintMicros;
  final List<String> failures;
}

/// Checks [level]: no short circuit in the stored solution, a fresh
/// solver run on the start board (an exhausted budget is never taken as
/// unsolvable: the verified witness already proves a solution), a hint
/// solve on a player-modified state, and its difficulty profile.
V2Check checkV2Level(LevelDefinition level) {
  final failures = <String>[];
  final solved = CircuitAnalyzer.analyze(
    level.puzzle.withBoard(level.solution.board),
  );
  final shorted = level.solution.board.positions.any(solved.isShorted);
  final conflicted = solved.receiverStates.values.contains(
    ReceiverState.conflicted,
  );
  if (shorted || conflicted) failures.add('stored solution has a short');

  final watch = Stopwatch()..start();
  final result = CircuitSolver.solve(level.puzzle, limits: v2Limits);
  final micros = watch.elapsedMicroseconds;
  switch (result.status) {
    case SolveStatus.unsolvable:
      failures.add('solver proves the start unsolvable');
    case SolveStatus.unknown:
      break;
    case SolveStatus.optimal || SolveStatus.feasible:
      final board = result.solution!;
      if (!CircuitAnalyzer.analyze(level.puzzle.withBoard(board)).isSolved) {
        failures.add('solver solution does not solve');
      }
      if (result.status == SolveStatus.optimal &&
          result.cost! > level.solution.cost) {
        failures.add('optimal ${result.cost} exceeds the witness');
      }
      if (level.solution.costIsProvenMinimum &&
          result.cost != level.solution.cost) {
        failures.add('proven ${level.solution.cost} but solver ${result.cost}');
      }
  }

  // A state real play produces, solved with the in-game hint budget.
  final random = SeededRandom(level.number);
  var board = level.puzzle.board;
  for (var t = 1 + random.nextInt(board.cellCount); t > 0; t--) {
    final p = random.pick(board.positions.toList());
    if (board.rotate(p) case Rotated(board: final next)) board = next;
  }
  final hintWatch = Stopwatch()..start();
  final hint = CircuitSolver.solve(
    level.puzzle.withBoard(board),
    limits: BoosterPlanner.interactiveLimits,
  );
  final hintMicros = hintWatch.elapsedMicroseconds;
  if (hint.status == SolveStatus.unsolvable) {
    failures.add('a player-reachable state was declared unsolvable');
  }

  if (level.number >= firstV2Level) {
    final profile = profileFor(level.number);
    if (!fitsProfile(
      level.number,
      level.rows,
      level.cols,
      level.metrics.receivers,
      level.solution.cost,
    )) {
      failures.add('outside its difficulty profile');
    }
    if (level.difficulty != profile.difficulty) {
      failures.add(
        'difficulty ${level.difficulty.name}, profile '
        '${profile.difficulty.name}',
      );
    }
    if (level.origin != LevelOrigin.generated) {
      failures.add('expected a generated level');
    }
  }
  return V2Check(
    level: level,
    status: result.status,
    solverCost: result.cost,
    solverMicros: micros,
    hintMicros: hintMicros,
    failures: failures,
  );
}
