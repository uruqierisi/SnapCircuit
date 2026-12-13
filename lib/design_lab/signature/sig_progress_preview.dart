import 'package:snap_circuit/design_lab/art/glyphs.dart';

/// Fixed preview progress shared by the Concept D menu, map and
/// collection, so the three screens agree. It is constant data: nothing
/// here reads or writes the production save.
abstract final class SigProgressPreview {
  /// Campaign length (GDD: 100 handcrafted levels).
  static const int levels = 100;

  /// Levels per sector; a device milestone closes each sector.
  static const int sectorSize = 10;
  static const int sectors = levels ~/ sectorSize;

  /// The next level to play in the preview.
  static const int current = 45;

  /// Original sector names (placeholders until the owner names them).
  static const List<String> sectorNames = [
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

  /// Devices in collection order (the source is not collected).
  static List<LabDevice> get devices =>
      LabDevice.values.where((d) => d != LabDevice.source).toList();

  /// Sector (0-based) of [level].
  static int sectorOf(int level) => (level - 1) ~/ sectorSize;

  /// Whether [level] closes its sector (a milestone).
  static bool isMilestone(int level) => level % sectorSize == 0;

  /// The device a completed sector [sector] unlocks.
  static LabDevice milestoneDevice(int sector) =>
      devices[sector % devices.length];

  /// Devices unlocked by the preview progress.
  static const int unlockedDevices = (current - 1) ~/ sectorSize;

  /// Preview best stars of a completed [level] (deterministic, varied);
  /// 0 for levels not yet completed.
  static int starsOf(int level) {
    if (level >= current) return 0;
    return const [3, 2, 3, 3, 1, 3, 2, 3, 3, 2][(level * 7) % 10];
  }

  /// Stars earned in [sector] and the most it can give.
  static (int, int) sectorStars(int sector) {
    final first = sector * sectorSize + 1;
    var got = 0;
    for (var l = first; l < first + sectorSize; l++) {
      got += starsOf(l);
    }
    return (got, sectorSize * 3);
  }

  static int get totalStars {
    var got = 0;
    for (var l = 1; l < current; l++) {
      got += starsOf(l);
    }
    return got;
  }
}
