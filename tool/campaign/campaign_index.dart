import 'dart:convert';
import 'dart:io';

import 'package:snap_circuit/game/levels/campaign_index.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';

import 'segment_builder.dart';

/// Writes `assets/levels/campaign_index.json`: the playable length is the
/// v1 file plus every contiguous v2 segment present, so a partially
/// generated campaign still ships only complete, verified segments.
void writeIndex() {
  const last = CampaignStructure.levels ~/ CampaignStructure.segmentSize;
  var segments = 1;
  while (segments < last && segmentExists(segments + 1)) {
    segments++;
  }
  final index = CampaignIndex(version: 2, segments: segments);
  File(CampaignIndex.assetPath).writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(index.toJson())}\n',
  );
}
