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

  /// Name of [sector]; sectors past the named list are numbered.
  static String nameOf(int sector) =>
      sector < names.length ? names[sector] : 'Sector ${sector + 1}';

  /// Whether [level] closes its sector.
  static bool isMilestone(int level) => level % size == 0;

  /// The milestone level of [sector].
  static int milestoneLevel(int sector) => (sector + 1) * size;

  /// The device shown at the milestone of [sector].
  static DeviceModel milestoneDevice(int sector) {
    final devices = DeviceModel.collectable;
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
