import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';

/// Phase 18B progression audit: one hierarchy everywhere, World (500
/// levels) › Sector (100) › Checkpoint (10) › Level (D-070). Before, the
/// first 100 levels called their 10-level units "sectors" (L11 "Sector 2 ·
/// Relay Yard") while level 140 read "Sector 2 · Checkpoint 4" for a
/// different 100-level range.
void main() {
  const cases = <int, String>{
    1: 'WORLD 1 · SECTOR 1 · CHECKPOINT 1 · STARTER GRID',
    10: 'WORLD 1 · SECTOR 1 · CHECKPOINT 1 · STARTER GRID',
    11: 'WORLD 1 · SECTOR 1 · CHECKPOINT 2 · RELAY YARD',
    20: 'WORLD 1 · SECTOR 1 · CHECKPOINT 2 · RELAY YARD',
    29: 'WORLD 1 · SECTOR 1 · CHECKPOINT 3 · COPPER FLATS',
    30: 'WORLD 1 · SECTOR 1 · CHECKPOINT 3 · COPPER FLATS',
    31: 'WORLD 1 · SECTOR 1 · CHECKPOINT 4 · SIGNAL WORKS',
    99: 'WORLD 1 · SECTOR 1 · CHECKPOINT 10 · PRIME NETWORK',
    100: 'WORLD 1 · SECTOR 1 · CHECKPOINT 10 · PRIME NETWORK',
    101: 'WORLD 1 · SECTOR 2 · CHECKPOINT 1',
    139: 'WORLD 1 · SECTOR 2 · CHECKPOINT 4',
    140: 'WORLD 1 · SECTOR 2 · CHECKPOINT 4',
    249: 'WORLD 1 · SECTOR 3 · CHECKPOINT 5',
    250: 'WORLD 1 · SECTOR 3 · CHECKPOINT 5',
    262: 'WORLD 1 · SECTOR 3 · CHECKPOINT 7',
    499: 'WORLD 1 · SECTOR 5 · CHECKPOINT 10',
    500: 'WORLD 1 · SECTOR 5 · CHECKPOINT 10',
    501: 'WORLD 2 · SECTOR 1 · CHECKPOINT 1',
    10000: 'WORLD 20 · SECTOR 5 · CHECKPOINT 10',
  };

  for (final MapEntry(key: level, value: label) in cases.entries) {
    test('level $level is $label', () {
      expect(CampaignSectors.placeOf(level), label);
    });
  }

  test('every level agrees with the campaign structure', () {
    for (var level = 1; level <= CampaignStructure.levels; level++) {
      final checkpoint = CampaignSectors.checkpointOf(level);
      final sector = CampaignStructure.sectorInWorld(level) + 1;
      final world = CampaignStructure.worldOf(level) + 1;
      expect(
        CampaignSectors.placeOf(level),
        startsWith('WORLD $world · SECTOR $sector · CHECKPOINT $checkpoint'),
      );
      expect(checkpoint, inInclusiveRange(1, 10));
      expect(
        (level - 1) ~/ 10 % 10 + 1,
        checkpoint,
        reason: 'checkpoint of level $level',
      );
    }
  });

  test('map plates of the original ten units say CHECKPOINT', () {
    expect(CampaignSectors.titleOf(0), 'CHECKPOINT 1');
    expect(CampaignSectors.titleOf(9), 'CHECKPOINT 10');
    expect(CampaignSectors.titleOf(13), 'LEVELS 131–140');
  });
}
