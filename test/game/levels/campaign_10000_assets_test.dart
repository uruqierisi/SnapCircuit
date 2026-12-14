import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/levels/campaign_index.dart';
import 'package:snap_circuit/game/levels/campaign_segment.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/levels/levels.dart';

/// The shipped 10,000-level campaign (Phase 16, D-070): exactly 10,000
/// unique, sequential levels in 100 segments, with the original 100
/// byte-for-byte unchanged since Phase 3 (commit cf19217).
void main() {
  test('levels 1-100 are byte-identical to the original campaign', () {
    final bytes = File('assets/levels/campaign_v1.json').readAsBytesSync();
    var hash = 0x811c9dc5; // FNV-1a, 32-bit
    for (final b in bytes) {
      hash = ((hash ^ b) * 0x01000193) & 0xffffffff;
    }
    expect(bytes.length, 205159);
    expect(hash, 0xffa62ec7);
  });

  test('the index ships exactly 10,000 levels in 100 segments', () {
    final index = CampaignIndex.decode(
      jsonDecode(File(CampaignIndex.assetPath).readAsStringSync()),
    );
    expect(index.segments, CampaignStructure.levels ~/ 100);
    expect(index.length, CampaignStructure.levels);
  });

  test('every level parses, validates and has a unique id', () {
    final v1 = Campaign.parse(
      File('assets/levels/campaign_v1.json').readAsStringSync(),
    );
    final ids = <String>{for (final l in v1.levels) l.id};
    var expected = v1.levels.length + 1;
    for (var s = 2; s <= CampaignStructure.levels ~/ 100; s++) {
      final segment = CampaignSegment.parse(
        File(CampaignSegment.assetPath(s)).readAsStringSync(),
        segment: s,
      );
      for (final level in segment.levels) {
        expect(level.number, expected++);
        expect(ids.add(level.id), isTrue, reason: 'duplicate ${level.id}');
      }
    }
    expect(ids, hasLength(CampaignStructure.levels));
    expect(ids, contains('c10000'));
  });
}
