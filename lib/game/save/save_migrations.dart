import 'package:snap_circuit/game/save/save_format_exception.dart';

/// Current save document version (TDD §7).
const int currentSaveVersion = 2;

/// Upgrades a save document from version `v` to `v + 1`.
typedef SaveMigration = Map<String, Object?> Function(Map<String, Object?>);

/// Registered upgrades, keyed by the version they upgrade from. Add one per
/// format change together with a fixture test of the old version.
const Map<int, SaveMigration> saveMigrations = {1: _v1ToV2};

/// v2 (Phase 6, D-056): owned boosters, and per-attempt Shuffle and
/// booster counters. A v1 player owns none and has used none.
Map<String, Object?> _v1ToV2(Map<String, Object?> json) {
  final active = json['active'];
  return {
    ...json,
    'inventory': const <String, Object?>{},
    'active': active is Map<String, Object?>
        ? {...active, 'shufflesUsed': 0, 'boostersUsed': 0}
        : active,
  };
}

/// Upgrades [json] to [target] by applying [migrations] in order.
/// Throws a [SaveFormatException] for unknown, future or unmigratable
/// versions.
Map<String, Object?> migrateSave(
  Map<String, Object?> json, {
  int target = currentSaveVersion,
  Map<int, SaveMigration> migrations = saveMigrations,
}) {
  final version = json['saveVersion'];
  if (version is! int || version < 1) {
    throw const SaveFormatException('save.saveVersion', 'missing or invalid');
  }
  if (version > target) {
    throw SaveFormatException(
      'save.saveVersion',
      'version $version is newer than supported $target',
    );
  }
  var current = json;
  for (var v = version; v < target; v++) {
    final migration = migrations[v];
    if (migration == null) {
      throw SaveFormatException('save.saveVersion', 'no migration from v$v');
    }
    current = {...migration(current), 'saveVersion': v + 1};
  }
  return current;
}
