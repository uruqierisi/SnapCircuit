import 'package:snap_circuit/game/save/save_format_exception.dart';

/// Current save document version (TDD §7).
const int currentSaveVersion = 8;

/// Upgrades a save document from version `v` to `v + 1`.
typedef SaveMigration = Map<String, Object?> Function(Map<String, Object?>);

/// Registered upgrades, keyed by the version they upgrade from. Add one per
/// format change together with a fixture test of the old version.
const Map<int, SaveMigration> saveMigrations = {
  1: _v1ToV2,
  2: _v2ToV3,
  3: _v3ToV4,
  4: _v4ToV5,
  5: _v5ToV6,
  6: _v6ToV7,
  7: _v7ToV8,
};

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

/// v3 (Phase 8, D-059): the player profile. Earlier players start with no
/// badge and zero lifetime counters (history before v3 was not recorded).
Map<String, Object?> _v2ToV3(Map<String, Object?> json) => {
  ...json,
  'profile': const <String, Object?>{
    'badge': null,
    'stats': <String, Object?>{
      'wins': 0,
      'failures': 0,
      'coinsEarned': 0,
      'coinsSpent': 0,
      'boostersUsed': 0,
      'purchases': 0,
    },
  },
};

/// v4 (Phase 9, D-061): daily rewards, Voltage Streak and daily challenge.
/// Earlier players start at the first reward with nothing claimed.
Map<String, Object?> _v3ToV4(Map<String, Object?> json) => {
  ...json,
  'daily': const <String, Object?>{
    'claims': 0,
    'lastClaimDay': null,
    'activeDays': <Object?>[],
    'voltageBonusDay': null,
    'challengeDay': null,
    'challengeWins': 0,
  },
};

/// v5 (Phase 10, D-063): power events. Earlier players have no event
/// progress yet.
Map<String, Object?> _v4ToV5(Map<String, Object?> json) => {
  ...json,
  'events': const <String, Object?>{},
};

/// v6 (Phase 11, D-064): rewarded-ad and interstitial pacing. Earlier
/// players have watched nothing.
Map<String, Object?> _v5ToV6(Map<String, Object?> json) => {
  ...json,
  'ads': const <String, Object?>{
    'day': null,
    'watched': 0,
    'tokens': <String, Object?>{},
    'lastRewardedMs': null,
    'lastInterstitialMs': null,
    'completions': 0,
  },
};

/// v7 (Phase 11.5, D-065): celebrations already presented. Null means
/// "not recorded yet": the codec then marks every milestone the save has
/// already reached as presented, so an update never replays old unlocks.
Map<String, Object?> _v6ToV7(Map<String, Object?> json) => {
  ...json,
  'celebrated': null,
};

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

/// v8 (Phase 12, D-066): the real-money purchase ledger. Earlier players
/// have bought nothing and own nothing.
Map<String, Object?> _v7ToV8(Map<String, Object?> json) => {
  ...json,
  'purchases': const <String, Object?>{
    'transactions': <Object?>[],
    'entitlements': <Object?>[],
  },
};
