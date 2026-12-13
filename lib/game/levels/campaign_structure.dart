/// Shape of the 10,000-level campaign (Phase 16, D-070): 20 worlds of
/// 500 levels, 5 sectors of 100 levels per world, and checkpoints of 10
/// levels. The original 100 levels form World 1 · Sector 1, and their ten
/// original 10-level sectors keep their names as checkpoints.
///
/// Level data ships in segments of [segmentSize] levels, loaded lazily.
abstract final class CampaignStructure {
  /// Levels in the full campaign.
  static const int levels = 10000;

  static const int levelsPerWorld = 500;
  static const int levelsPerSector = 100;
  static const int sectorsPerWorld = levelsPerWorld ~/ levelsPerSector;
  static const int levelsPerCheckpoint = 10;

  /// Levels per data segment (one sector).
  static const int segmentSize = levelsPerSector;

  static const int worlds = levels ~/ levelsPerWorld;

  /// Original world names (D-070). Refined autonomously; no third-party
  /// names or themes.
  static const List<String> worldNames = [
    'Starter Power Grid',
    'Relay District',
    'Robotics Laboratory',
    'Battery Factory',
    'Neon Network',
    'High Voltage Station',
    'Industrial Automation',
    'Solar Research Facility',
    'Fusion Laboratory',
    'Underground Power Vault',
    'Quantum Circuit Center',
    'Autonomous City',
    'Magnetic Core',
    'Orbital Power Station',
    'Deep Energy Reactor',
    'Cryogenic Laboratory',
    'Electric Megacity',
    'Advanced Fusion Grid',
    'Infinite Power Network',
    'Ultimate Circuit Core',
  ];

  /// Stable id of 1-based level [number]: `c001`…`c999`, then `c1000`…
  /// (ids of the original 100 levels never change).
  static String levelId(int number) => 'c${number.toString().padLeft(3, '0')}';

  /// The level number encoded in campaign [id], or null for other ids
  /// (daily challenges, malformed text).
  static int? numberOf(String id) {
    // Hot path (progress over 10,000 levels): no RegExp, no allocation.
    final length = id.length;
    if (length < 4 || length > 6 || id.codeUnitAt(0) != 0x63) return null;
    var n = 0;
    for (var i = 1; i < length; i++) {
      final digit = id.codeUnitAt(i) - 0x30;
      if (digit < 0 || digit > 9) return null;
      n = n * 10 + digit;
    }
    // Canonical form only: three digits, or more without a leading zero.
    if (n < 1 || (length > 4 && id.codeUnitAt(1) == 0x30)) return null;
    return n;
  }

  /// 0-based world of 1-based [level].
  static int worldOf(int level) => (level - 1) ~/ levelsPerWorld;

  /// 0-based sector across the whole campaign (0…99) of [level].
  static int sectorOf(int level) => (level - 1) ~/ levelsPerSector;

  /// 0-based sector within its world (0…4).
  static int sectorInWorld(int level) => sectorOf(level) % sectorsPerWorld;

  /// 1-based data segment holding [level].
  static int segmentOf(int level) => (level - 1) ~/ segmentSize + 1;

  static int firstOfSegment(int segment) => (segment - 1) * segmentSize + 1;

  static int firstOfWorld(int world) => world * levelsPerWorld + 1;

  static int firstOfSector(int sector) => sector * levelsPerSector + 1;

  static String worldName(int world) =>
      world < worldNames.length ? worldNames[world] : 'World ${world + 1}';

  /// "World 3 · Sector 2" style label of global [sector].
  static String sectorLabel(int sector) =>
      'WORLD ${sector ~/ sectorsPerWorld + 1} · '
      'SECTOR ${sector % sectorsPerWorld + 1}';

  /// Completed-level counts that earn a landmark celebration.
  static const List<int> landmarks = [1000, 2500, 5000, 7500];
}
