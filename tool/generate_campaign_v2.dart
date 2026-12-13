import 'dart:io';

import 'package:snap_circuit/game/levels/campaign_segment.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';

import 'campaign/campaign_index.dart';
import 'campaign/segment_builder.dart';

/// Resumable generator for campaign v2 levels 101–10,000 (Phase 16).
///
/// Usage: `dart run tool/generate_campaign_v2.dart <command>`
/// - `--next <n>`: build the next n missing segments, in order.
/// - `--resume`: build every missing segment, in order.
/// - `--check <a>-<b>`: rebuild segments a…b in memory and compare them
///   with the files (determinism); writes nothing.
///
/// Each finished segment is written at once with its checkpoint record,
/// so an interrupted run resumes at the first missing segment. Segments
/// are built strictly in order: each must not repeat any earlier level.
Future<void> main(List<String> args) async {
  const last = CampaignStructure.levels ~/ CampaignStructure.segmentSize;
  final check = _value(args, '--check');
  if (check != null) {
    final [a, b] = check.split('-').map(int.parse).toList();
    exitCode = _check(a, b) ? 0 : 1;
    return;
  }
  final next = _value(args, '--next');
  if (next == null && !args.contains('--resume')) {
    stderr.writeln('Usage: --next <n> | --resume | --check <a>-<b>');
    exitCode = 64;
    return;
  }
  var start = 2;
  while (start <= last && segmentExists(start)) {
    start++;
  }
  final end = next == null
      ? last
      : (start + int.parse(next) - 1).clamp(2, last);
  if (start > end) {
    stdout.writeln('All segments present.');
    writeIndex();
    return;
  }
  stdout.writeln('Loading fingerprints of levels before segment $start…');
  final taken = takenBefore(start);
  for (var s = start; s <= end; s++) {
    final watch = Stopwatch()..start();
    final (segment, records) = buildSegment(s, taken, log: stdout.writeln);
    final file = File(CampaignSegment.assetPath(s));
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(segment.encode());
    writeCheckpoint(s, records, watch.elapsedMicroseconds);
    stdout.writeln(
      'SEGMENT $s done (levels ${segment.first}–'
      '${segment.first + segment.levels.length - 1}) in '
      '${watch.elapsed.inSeconds} s',
    );
    writeIndex();
  }
}

bool _check(int a, int b) {
  var ok = true;
  final taken = takenBefore(a);
  for (var s = a; s <= b; s++) {
    final (segment, _) = buildSegment(s, taken);
    final same =
        File(CampaignSegment.assetPath(s)).readAsStringSync() ==
        segment.encode();
    stdout.writeln('segment $s: ${same ? 'reproducible' : 'MISMATCH'}');
    ok = ok && same;
  }
  return ok;
}

String? _value(List<String> args, String flag) {
  final i = args.indexOf(flag);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
}
