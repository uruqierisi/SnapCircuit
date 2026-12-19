import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';

/// How the campaign is presented as a power network: consecutive sectors
/// of [size] levels, each closed by a device milestone. This is content,
/// not a rule: it unlocks nothing and pays nothing (D-055).
abstract final class CampaignSectors {
  /// Levels per sector; the last level of a sector is its milestone.
  static const int size = 10;

  /// Sector names. Placeholder copy, centralised here until the owner
  /// approves final names (docs/PHASE5_5_PRODUCTION_INTEGRATION_REPORT.md).
  static const List<String> names = [
    'Starter Grid',
    'Relay Yard',
    'Copper Flats',
    'Signal Works',
    'Junction City',
    'Transformer Ridge',
    'Neon Docks',
    'Turbine Heights',
    'Core Array',
    'Prime Network',
  ];

  /// Sectors needed for [levels] levels.
  static int countFor(int levels) => (levels + size - 1) ~/ size;

  /// Sector (0-based) of 1-based [level].
  static int sectorOf(int level) => (level - 1) ~/ size;

  /// Name of [sector]. Past the original ten, 10-level sectors are the
  /// checkpoints of their 100-level sector (Phase 16, D-070).
  static String nameOf(int sector) => sector < names.length
      ? names[sector]
      : 'Checkpoint ${sector % names.length + 1}';

  /// 1-based checkpoint (10-level unit) of [level] within its 100-level
  /// sector.
  static int checkpointOf(int level) =>
      sectorOf(level) % (CampaignStructure.levelsPerSector ~/ size) + 1;

  /// Where [level] sits, for every label (Phase 18B: one hierarchy,
  /// World › Sector › Checkpoint › Level, D-070). The original 100 levels
  /// are World 1 · Sector 1; their ten named units are its checkpoints:
  /// "WORLD 1 · SECTOR 1 · CHECKPOINT 3 · COPPER FLATS", then
  /// "WORLD 1 · SECTOR 2 · CHECKPOINT 4" for level 140.
  static String placeOf(int level) {
    final sector = sectorOf(level);
    final place =
        'WORLD ${CampaignStructure.worldOf(level) + 1} · '
        'SECTOR ${CampaignStructure.sectorInWorld(level) + 1} · '
        'CHECKPOINT ${checkpointOf(level)}';
    return sector < names.length
        ? '$place · ${nameOf(sector).toUpperCase()}'
        : place;
  }

  /// Plate title of [sector] (a 10-level unit) on the map: "CHECKPOINT 3"
  /// for the original ten, the level range after them.
  static String titleOf(int sector) => sector < names.length
      ? 'CHECKPOINT ${sector + 1}'
      : 'LEVELS ${sector * size + 1}–${(sector + 1) * size}';

  /// Whether [level] closes its sector.
  static bool isMilestone(int level) => level % size == 0;

  /// The milestone level of [sector].
  static int milestoneLevel(int sector) => (sector + 1) * size;

  /// The device shown at the milestone of [sector].
  static DeviceModel milestoneDevice(int sector) {
    final devices = DeviceModel.original;
    return devices[sector % devices.length];
  }

  /// The milestone level that reveals [device] in the collection, or null
  /// when no sector of a [levels]-level campaign features it.
  static int? milestoneOf(DeviceModel device, {required int levels}) {
    for (var s = 0; s < countFor(levels); s++) {
      if (milestoneDevice(s) == device) return milestoneLevel(s);
    }
    return null;
  }
}
