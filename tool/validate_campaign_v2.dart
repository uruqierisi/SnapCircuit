import 'dart:convert';
import 'dart:io';

import 'package:snap_circuit/game/generation/puzzle_signature.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/levels/levels.dart';

import 'campaign/segment_builder.dart';
import 'campaign/v2_checks.dart';
import 'campaign/v2_report.dart';

/// Validates the 10,000-level campaign (Phase 16) independently of how
/// it was generated: strict segment load (schema, numbering, witness,
/// budget, stars, not solved at start), no shorts in the solution, a
/// fresh solver run, a hint-budget solve of a played state, the
/// difficulty profile, and duplicates across the whole campaign.
///
/// Usage: `dart run tool/validate_campaign_v2.dart <scope> [options]`
/// - `--level <n>` | `--range <a>-<b>` | `--all`
/// - `--report <dir>`: with `--all`, writes the validation and difficulty
///   reports into `<dir>` (docs/).
/// Exits 1 on any failure; never reports a level it did not check.
Future<void> main(List<String> args) async {
  final total = Stopwatch()..start();
  final (from, to) = _scope(args);
  final failures = <String>[];
  final checks = <V2Check>[];
  final prints = <String, String>{};
  final v1 = Campaign.parse(File(v1Path).readAsStringSync());

  Iterable<LevelDefinition> levelsIn(int segment) sync* {
    if (segment == 1) {
      yield* v1.levels;
      return;
    }
    if (!segmentExists(segment)) {
      failures.add('segment $segment is missing');
      return;
    }
    try {
      yield* readSegment(segment).levels;
    } on LevelFormatException catch (e) {
      failures.add('segment $segment rejected: $e');
    }
  }

  final all = args.contains('--all');
  final firstSegment = all ? 1 : CampaignStructure.segmentOf(from);
  final lastSegment = CampaignStructure.segmentOf(to);
  var ids = 0;
  for (var s = firstSegment; s <= lastSegment; s++) {
    for (final level in levelsIn(s)) {
      ids++;
      if (all) {
        final print = topologyFingerprint(level.puzzle, level.solution.board);
        final twin = prints[print];
        if (twin != null) failures.add('${level.id}: duplicate of $twin');
        prints[print] = level.id;
      }
      if (level.number < from || level.number > to) continue;
      final check = checkV2Level(level);
      checks.add(check);
      failures.addAll(check.failures.map((f) => '${level.id}: $f'));
    }
    stdout.writeln('segment $s checked (${checks.length} levels so far)');
  }
  if (all && ids != CampaignStructure.levels) {
    failures.add('expected ${CampaignStructure.levels} levels, found $ids');
  }
  stdout.writeln(
    'Checked ${checks.length} levels in ${total.elapsed.inSeconds} s; '
    '${failures.isEmpty ? 'PASS' : 'FAIL (${failures.length})'}',
  );
  failures.take(50).forEach(stderr.writeln);
  final report = _value(args, '--report');
  if (all && report != null) {
    final records = [
      for (var s = 2; s <= lastSegment; s++)
        if (File(checkpointPath(s)).existsSync())
          jsonDecode(File(checkpointPath(s)).readAsStringSync())
              as Map<String, Object?>,
    ];
    writeV2Reports(
      report,
      checks: checks,
      failures: failures,
      uniquePrints: prints.length,
      records: records,
      seconds: total.elapsed.inSeconds,
    );
  }
  exitCode = failures.isEmpty ? 0 : 1;
}

(int, int) _scope(List<String> args) {
  final level = _value(args, '--level');
  if (level != null) return (int.parse(level), int.parse(level));
  final range = _value(args, '--range');
  if (range != null) {
    final [a, b] = range.split('-').map(int.parse).toList();
    return (a, b);
  }
  return (1, CampaignStructure.levels);
}

String? _value(List<String> args, String flag) {
  final i = args.indexOf(flag);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
}
