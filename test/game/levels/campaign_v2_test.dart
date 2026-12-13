import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/generation/puzzle_signature.dart';
import 'package:snap_circuit/game/levels/campaign_index.dart';
import 'package:snap_circuit/game/levels/campaign_segment.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/levels/levels.dart';

void main() {
  final v1 = Campaign.parse(
    File('assets/levels/campaign_v1.json').readAsStringSync(),
  );
  CampaignSegment segment(int s) => CampaignSegment.parse(
    File(CampaignSegment.assetPath(s)).readAsStringSync(),
    segment: s,
  );

  group('structure', () {
    test('20 worlds of 5 sectors of 100 levels make exactly 10,000', () {
      expect(CampaignStructure.levels, 10000);
      expect(CampaignStructure.worlds, 20);
      expect(CampaignStructure.worldNames, hasLength(20));
      expect(CampaignStructure.sectorsPerWorld, 5);
      expect(CampaignStructure.worldOf(500), 0);
      expect(CampaignStructure.worldOf(501), 1);
      expect(CampaignStructure.worldOf(10000), 19);
      expect(CampaignStructure.sectorOf(100), 0);
      expect(CampaignStructure.sectorOf(101), 1);
      expect(CampaignStructure.sectorInWorld(501), 0);
      expect(CampaignStructure.sectorLabel(5), 'WORLD 2 · SECTOR 1');
      expect(CampaignStructure.segmentOf(100), 1);
      expect(CampaignStructure.segmentOf(101), 2);
      expect(CampaignStructure.segmentOf(10000), 100);
    });

    test('level ids are stable, unique and reversible for all 10,000', () {
      expect(CampaignStructure.levelId(1), 'c001');
      expect(CampaignStructure.levelId(100), 'c100');
      expect(CampaignStructure.levelId(1000), 'c1000');
      expect(CampaignStructure.levelId(10000), 'c10000');
      final ids = {
        for (var n = 1; n <= CampaignStructure.levels; n++)
          CampaignStructure.levelId(n),
      };
      expect(ids, hasLength(10000));
      for (var n = 1; n <= CampaignStructure.levels; n += 37) {
        expect(CampaignStructure.numberOf(CampaignStructure.levelId(n)), n);
      }
      for (final bad in ['c0001', 'c01', 'x100', 'c100000', 'daily-1']) {
        expect(CampaignStructure.numberOf(bad), isNull, reason: bad);
      }
    });

    test('the original 100 levels keep their ids and numbers', () {
      for (final l in v1.levels) {
        expect(l.id, CampaignStructure.levelId(l.number));
      }
    });
  });

  group('segmented campaign', () {
    test('declares its full length and loads segments on demand', () {
      final campaign = v1.withLength(10000);
      expect(campaign.length, 10000);
      expect(campaign.byNumber(100)?.id, 'c100');
      expect(campaign.byNumber(101), isNull, reason: 'not loaded yet');
      final loaded = campaign.withSegment(segment(2));
      expect(loaded.byNumber(101)?.id, 'c101');
      expect(loaded.byId('c150')?.number, 150);
      expect(loaded.byNumber(100)?.id, 'c100');
      expect(campaign.byNumber(101), isNull, reason: 'immutable');
    });

    test('keeps segment 1 and at most four others, never pinned ones', () {
      var campaign = v1.withLength(10000);
      for (final s in [2, 3, 4, 5, 6]) {
        campaign = campaign.withSegment(segment(s), pinned: {2});
      }
      expect(campaign.loadedSegments, {1, 2, 4, 5, 6});
      campaign = campaign.withSegment(segment(3));
      expect(campaign.loadedSegments, hasLength(5));
      expect(campaign.loadedSegments, contains(1));
      expect(campaign.byNumber(250)?.id, 'c250');
    });

    test('segment files round-trip and reject wrong numbering', () {
      final s2 = segment(2);
      expect(s2.levels, hasLength(100));
      expect(s2.first, 101);
      final text = File(CampaignSegment.assetPath(2)).readAsStringSync();
      expect(s2.encode(), text);
      expect(
        () => CampaignSegment.parse(text, segment: 3),
        throwsA(isA<LevelFormatException>()),
      );
    });

    test('the index matches the segment files present', () {
      final index = CampaignIndex.decode(
        jsonDecode(File(CampaignIndex.assetPath).readAsStringSync()),
      );
      for (var s = 2; s <= index.segments; s++) {
        expect(
          File(CampaignSegment.assetPath(s)).existsSync(),
          isTrue,
          reason: 'segment $s',
        );
      }
      expect(index.length, index.segments * 100);
    });
  });

  group('topology fingerprint', () {
    final level = v1.levels.firstWhere((l) => l.metrics.channels >= 2);

    test('ignores channel labels', () {
      final p = level.puzzle;
      final swapped = CircuitPuzzle(
        board: p.board,
        sources: [
          for (final s in p.sources)
            PowerSource(
              id: s.id,
              anchor: s.anchor,
              channel: ChannelId(level.metrics.channels - 1 - s.channel.value),
            ),
        ],
        receivers: [
          for (final r in p.receivers)
            Receiver(
              id: r.id,
              kind: r.kind,
              anchor: r.anchor,
              channel: ChannelId(level.metrics.channels - 1 - r.channel.value),
              required: r.required,
            ),
        ],
      );
      expect(
        topologyFingerprint(swapped, level.solution.board),
        topologyFingerprint(p, level.solution.board),
      );
    });

    test('distinguishes different levels of the original campaign', () {
      final prints = {
        for (final l in v1.levels)
          topologyFingerprint(l.puzzle, l.solution.board),
      };
      expect(prints, hasLength(v1.levels.length));
    });
  });
}
