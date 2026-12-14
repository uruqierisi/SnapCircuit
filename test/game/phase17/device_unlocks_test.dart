import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/receiver.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/game/progression/device_unlocks.dart';

void main() {
  const levels = CampaignStructure.levels;

  test('twenty expansion devices, one per world, five per family', () {
    final expansion = DeviceModel.expansion;
    expect(expansion, hasLength(20));
    expect([for (final d in expansion) d.world], List.generate(20, (i) => i));
    for (final kind in DeviceKind.values) {
      expect(expansion.where((d) => d.family == kind), hasLength(5));
    }
    expect({for (final d in DeviceModel.values) d.label}, hasLength(31));
    expect(DeviceModel.collectable, hasLength(30));
  });

  test('the original ten keep their milestones and sector cycle', () {
    expect(DeviceModel.original, hasLength(10));
    for (final (i, d) in DeviceModel.original.indexed) {
      expect(DeviceUnlocks.levelOf(d, levels: levels), (i + 1) * 10);
      expect(CampaignSectors.milestoneDevice(i), d);
      expect(CampaignSectors.milestoneDevice(i + 10), d);
    }
  });

  test('expansion devices unlock mid-world, never in levels 1–100', () {
    for (final d in DeviceModel.expansion) {
      final level = DeviceUnlocks.levelOf(d, levels: levels);
      expect(level, d.world! * 500 + 250);
      expect(level, greaterThan(100));
      expect(DeviceUnlocks.expansionAt(level!), d);
    }
    expect(
      DeviceUnlocks.levelOf(DeviceModel.chargingStation, levels: 100),
      isNull,
    );
    expect(DeviceUnlocks.expansionAt(251), isNull);
    expect(DeviceUnlocks.expansionAt(500), isNull);
  });

  test('levels 1–250 and daily challenges keep the original looks', () {
    for (var level = 1; level <= 250; level++) {
      for (final kind in DeviceKind.values) {
        for (var i = 0; i < 4; i++) {
          expect(
            DeviceUnlocks.boardModel(kind, level, i),
            DeviceModel.fromKind(kind),
          );
        }
      }
    }
    for (final kind in DeviceKind.values) {
      expect(
        DeviceUnlocks.boardModel(kind, null, 0),
        DeviceModel.fromKind(kind),
      );
    }
  });

  test('board variants stay in the family, are deterministic and unlocked', () {
    for (final level in [251, 777, 5000, 9999, 10000]) {
      for (final kind in DeviceKind.values) {
        for (var i = 0; i < 6; i++) {
          final m = DeviceUnlocks.boardModel(kind, level, i);
          expect(m, DeviceUnlocks.boardModel(kind, level, i));
          if (m.isExpansion) {
            expect(m.family, kind);
            expect(DeviceUnlocks.levelOf(m, levels: levels), lessThan(level));
          } else {
            expect(m, DeviceModel.fromKind(kind));
          }
        }
      }
    }
    final late = {
      for (var l = 9000; l < 9100; l++)
        DeviceUnlocks.boardModel(DeviceKind.lamp, l, 0),
    };
    expect(late.length, greaterThan(3), reason: 'variety late in the game');
  });
}
