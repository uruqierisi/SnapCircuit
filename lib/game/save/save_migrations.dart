import 'package:snap_circuit/game/save/save_format_exception.dart';

/// Current save document version (TDD §7).
const int currentSaveVersion = 1;

/// Upgrades a save document from version `v` to `v + 1`.
typedef SaveMigration = Map<String, Object?> Function(Map<String, Object?>);

/// Registered upgrades, keyed by the version they upgrade from. Add one per
/// format change together with a fixture test of the old version.
const Map<int, SaveMigration> saveMigrations = {};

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
