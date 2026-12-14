import 'dart:io';

import 'package:snap_circuit/game/generation/puzzle_signature.dart';
import 'package:snap_circuit/game/levels/campaign_segment.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';

import 'campaign/budget_corrections.dart';
import 'campaign/segment_builder.dart';

/// Applies the Phase 17 P9 budget corrections to the shipped segment
/// files in place (owner decision): only the listed levels change, and
/// only their stored solution, cost, budget, stars, metrics and
/// validation record. Levels 1–100 (`campaign_v1.json`) are never read
/// for writing. Idempotent: a level already corrected is re-proven and
/// rewritten byte-identically.
///
/// Usage: `dart run tool/apply_budget_corrections.dart [--dry-run]`
Future<void> main(List<String> args) async {
  final dryRun = args.contains('--dry-run');
  final segments = {
    for (final n in provenOptima.keys) CampaignStructure.segmentOf(n),
  }.toList()..sort();
  var changed = 0;
  for (final s in segments) {
    final before = readSegment(s);
    final levels = [
      for (final l in before.levels)
        if (isBudgetCorrected(l.number))
          () {
            // The seed must still rebuild the stored witness, so later
            // segments keep their duplicate checks (generator --check).
            final stored = topologyFingerprint(l.puzzle, l.solution.board);
            if (l.solution.cost != provenOptima[l.number] &&
                generationFingerprint(l) != stored) {
              throw StateError('${l.id}: seed does not rebuild the witness');
            }
            final c = correctBudget(l);
            stdout.writeln(
              '${l.id}: cost ${l.solution.cost} → ${c.solution.cost}, '
              'budget ${l.moveBudget} → ${c.moveBudget}, '
              '3★ ${l.stars.three} → ${c.stars.three}',
            );
            return c;
          }()
        else
          l,
    ];
    final after = CampaignSegment(
      segment: s,
      version: correctedSegmentVersion,
      levels: levels,
    );
    final text = after.encode();
    final file = File(CampaignSegment.assetPath(s));
    if (file.readAsStringSync() != text) {
      changed++;
      if (!dryRun) file.writeAsStringSync(text);
    }
  }
  stdout.writeln(
    '${provenOptima.length} levels in ${segments.length} segments; '
    '$changed segment files ${dryRun ? 'would change' : 'rewritten'}.',
  );
}
