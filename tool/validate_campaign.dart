import 'dart:io';

import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/generation/puzzle_signature.dart';
import 'package:snap_circuit/game/generation/seeded_random.dart';
import 'package:snap_circuit/game/levels/levels.dart';
import 'package:snap_circuit/game/solver/solver.dart';

import 'campaign/campaign_builder.dart' show buildLimits;
import 'campaign/campaign_report.dart';

/// Validates `assets/levels/campaign_v1.json` independently of how it was
/// built: strict schema load, witness checks, a fresh solver run on every
/// start board and on random player-modified boards, and duplicate checks.
///
/// Usage: `dart run tool/validate_campaign.dart [--report <path.md>]`
/// Exits with code 1 on any failure.
Future<void> main(List<String> args) async {
  const path = 'assets/levels/campaign_v1.json';
  final text = File(path).readAsStringSync();

  final loadWatch = Stopwatch()..start();
  final Campaign campaign;
  try {
    campaign = Campaign.parse(text);
  } on LevelFormatException catch (e) {
    stderr.writeln('FAIL: $e');
    exitCode = 1;
    return;
  }
  final loadMicros = loadWatch.elapsedMicroseconds;

  final failures = <String>[];
  final rows = <LevelReportRow>[];
  final signatures = <String, String>{};
  for (final level in campaign.levels) {
    final row = checkLevel(level, failures);
    rows.add(row);
    final signature = puzzleSignature(level.puzzle, level.solution.board);
    final twin = signatures[signature];
    if (twin != null) failures.add('${level.id}: duplicate layout of $twin');
    signatures[signature] = level.id;
  }

  for (final row in rows) {
    stdout.writeln(row.summary);
  }
  stdout.writeln(
    'Loaded and validated ${campaign.levels.length} levels in '
    '${(loadMicros / 1000).toStringAsFixed(1)} ms',
  );
  final reportIndex = args.indexOf('--report');
  if (reportIndex >= 0 && reportIndex + 1 < args.length) {
    final report = buildReport(
      campaign,
      rows,
      loadMicros,
      failures,
      environment: _environment(),
    );
    File(args[reportIndex + 1]).writeAsStringSync(report);
    stdout.writeln('Wrote ${args[reportIndex + 1]}');
  }
  if (failures.isEmpty) {
    stdout.writeln('PASS: all ${campaign.levels.length} levels valid.');
  } else {
    failures.forEach(stderr.writeln);
    stderr.writeln('FAIL: ${failures.length} problem(s).');
    exitCode = 1;
  }
}

LevelReportRow checkLevel(LevelDefinition level, List<String> failures) {
  void fail(String message) => failures.add('${level.id}: $message');

  final watch = Stopwatch()..start();
  final result = CircuitSolver.solve(level.puzzle, limits: buildLimits);
  final micros = watch.elapsedMicroseconds;

  switch (result.status) {
    case SolveStatus.unsolvable:
      fail('solver proves the start unsolvable');
    case SolveStatus.unknown:
      // Not a failure on its own: the stored witness is already verified.
      break;
    case SolveStatus.optimal || SolveStatus.feasible:
      _verify(level.puzzle, result, fail);
      if (result.cost! > level.solution.cost &&
          result.status == SolveStatus.optimal) {
        fail('optimal ${result.cost} exceeds the witness cost');
      }
      if (level.solution.costIsProvenMinimum &&
          result.cost != level.solution.cost) {
        fail('proven minimum ${level.solution.cost} but solver ${result.cost}');
      }
  }

  // The solver must also handle states real play produces.
  final random = SeededRandom(level.number);
  final replayMicros = <int>[];
  final replayNodes = <int>[];
  for (var i = 0; i < playerStatesPerLevel; i++) {
    var board = level.puzzle.board;
    final taps = 1 + random.nextInt(level.puzzle.board.cellCount);
    for (var t = 0; t < taps; t++) {
      final position = random.pick(board.positions.toList());
      if (board.rotate(position) case Rotated(board: final next)) {
        board = next;
      }
    }
    final played = level.puzzle.withBoard(board);
    final replayWatch = Stopwatch()..start();
    final replay = CircuitSolver.solve(played, limits: buildLimits);
    replayMicros.add(replayWatch.elapsedMicroseconds);
    replayNodes.add(replay.nodesExplored);
    if (replay.status == SolveStatus.unsolvable) {
      fail('a player-reachable state was declared unsolvable');
    } else if (replay.hasSolution) {
      _verify(played, replay, fail);
    }
  }

  return LevelReportRow(
    level: level,
    solverStatus: result.status,
    solverCost: result.cost,
    solverNodes: result.nodesExplored,
    solverMicros: micros,
    replayMicros: replayMicros,
    replayNodes: replayNodes,
  );
}

void _verify(
  CircuitPuzzle puzzle,
  SolveResult result,
  void Function(String) fail,
) {
  final solution = result.solution!;
  if (!CircuitAnalyzer.analyze(puzzle.withBoard(solution)).isSolved) {
    fail('solver solution does not solve');
  }
  if (rotationCost(puzzle.board, solution) != result.cost) {
    fail('solver cost does not match its solution');
  }
}

String _environment() {
  final exe = Platform.executable.toLowerCase();
  final aot = !exe.endsWith('dart.exe') && !exe.endsWith('dart');
  final dart = Platform.version.split(' ').first;
  return '${Platform.operatingSystem} ${Platform.operatingSystemVersion}, '
      '${Platform.numberOfProcessors} logical CPUs, Dart $dart, '
      '${aot ? 'AOT-compiled executable' : 'JIT (dart run)'}';
}
