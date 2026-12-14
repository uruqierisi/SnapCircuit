import 'dart:io';

import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/levels/levels.dart';

import 'campaign/segment_builder.dart' show readSegment, segmentExists, v1Path;
import 'difficulty/audit_report.dart';
import 'difficulty/level_audit.dart';
import 'difficulty/unproven_probe.dart';

/// Read-only difficulty audit of the shipped campaign (Phase 17 §19).
///
/// Loads one segment at a time, keeps a small [LevelAudit] per level and
/// drops the segment, then writes aggregate tables (per world, tier,
/// wave slot, sector), spikes, plateaus, repetition and the levels whose
/// optimum is not proven. Never writes level data.
///
/// The solver is not re-run by default: proven/feasible/exhausted comes
/// from each level's stored validation record (written by generation and
/// re-confirmed by `validate_campaign_v2.dart`).
///
/// Usage: `dart run tool/audit_difficulty.dart [options]`
/// - `--out <file>`: report path (default docs/PHASE17_DIFFICULTY_AUDIT.md).
///   Only the generated block between the audit markers is replaced.
/// - `--sample <n>`: audit every n-th segment only (quick look; segment 1
///   always included). Default 1 = all segments.
/// - `--probe-unproven <maxNodes>`: re-solve every level whose stored cost
///   is not proven minimal with this node cap (audit-only, capped,
///   deterministic). Off by default.
void main(List<String> args) {
  final watch = Stopwatch()..start();
  final out = _value(args, '--out') ?? 'docs/PHASE17_DIFFICULTY_AUDIT.md';
  final sample = int.parse(_value(args, '--sample') ?? '1');
  final probeNodes = switch (_value(args, '--probe-unproven')) {
    final v? => int.parse(v),
    null => null,
  };
  if (sample < 1) throw ArgumentError.value(sample, '--sample', 'must be ≥ 1');

  final audits = <LevelAudit>[];
  final probes = <ProbeResult>[];
  var segments = 0;
  final last = CampaignStructure.segmentOf(CampaignStructure.levels);
  for (var s = 1; s <= last; s++) {
    if (s > 1 && (s - 1) % sample != 0) continue;
    final levels = _load(s);
    if (levels == null) continue;
    segments++;
    for (final level in levels) {
      audits.add(LevelAudit.of(level));
      if (probeNodes != null && !level.solution.costIsProvenMinimum) {
        probes.add(probe(level, probeNodes));
      }
    }
    if (s % 10 == 0) stdout.writeln('segment $s audited (${audits.length})');
  }
  final seconds = watch.elapsedMilliseconds / 1000;
  writeAudit(
    out,
    AuditRun(
      levels: audits,
      segments: segments,
      seconds: seconds,
      probes: probes,
      probeNodes: probeNodes,
    ),
  );
  stdout.writeln(
    'Audited ${audits.length} levels from $segments segments in '
    '${seconds.toStringAsFixed(1)} s'
    '${probeNodes == null ? '' : ' (incl. ${probes.length} probes)'}; '
    'wrote $out',
  );
}

/// Levels of [segment], or null (with a warning) if it is missing.
List<LevelDefinition>? _load(int segment) {
  if (segment == 1) {
    return Campaign.parse(File(v1Path).readAsStringSync()).levels;
  }
  if (!segmentExists(segment)) {
    stderr.writeln('segment $segment missing, skipped');
    return null;
  }
  return readSegment(segment).levels;
}

String? _value(List<String> args, String flag) {
  final i = args.indexOf(flag);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
}
