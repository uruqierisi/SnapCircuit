import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/game/progression/device_unlocks.dart';
import 'package:snap_circuit/game/save/save_format_exception.dart';

/// Current save document version (TDD §7).
const int currentSaveVersion = 12;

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
  8: _v8ToV9,
  9: _v9ToV10,
  10: _v10ToV11,
  11: _v11ToV12,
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

/// v9 (Phase 17, D-072): Journey Rewards, the Daily Power Spin and album
/// views. Nothing is paid retroactively: nodes the player already passed
/// are settled as legacy. Devices already collected count as seen, and
/// expansion devices the player passed long ago are marked celebrated, so
/// an update never plays a burst of unlock popups.
Map<String, Object?> _v8ToV9(Map<String, Object?> json) {
  final reached = _highestCompleted(json['progress']);
  final baseline = reached - reached % 10;
  final collected = [
    for (final d in DeviceModel.collectable)
      if ((DeviceUnlocks.levelOf(d, levels: CampaignStructure.levels) ??
              reached + 1) <=
          reached)
        d,
  ];
  final celebrated = json['celebrated'];
  return {
    ...json,
    'celebrated': celebrated is List<Object?>
        ? {
            ...celebrated,
            for (final d in collected)
              if (d.isExpansion) 'device:${d.name}',
          }.toList()
        : celebrated,
    'rewards': <String, Object?>{
      'journey': <String, Object?>{
        'baseline': baseline,
        'through': baseline,
        'claimed': <Object?>[],
      },
      'spin': const <String, Object?>{
        'lastDay': null,
        'lastSection': null,
        'spins': 0,
      },
      'seenDevices': [for (final d in collected) d.name],
    },
  };
}

/// The highest campaign level with saved stars (0 when none; malformed
/// progress is left for the decoder to report).
int _highestCompleted(Object? progress) {
  if (progress is! Map<String, Object?>) return 0;
  final best = progress['bestStars'];
  if (best is! Map<String, Object?>) return 0;
  var highest = 0;
  for (final id in best.keys) {
    final n = CampaignStructure.numberOf(id);
    if (n != null && n > highest) highest = n;
  }
  return highest;
}

/// v10 (Phase 17.9, D-073): cosmetics. Earlier players own none and use
/// the free default looks; balances are untouched.
Map<String, Object?> _v9ToV10(Map<String, Object?> json) => {
  ...json,
  'cosmetics': <String, Object?>{
    'owned': <Object?>[],
    'equipped': <String, Object?>{},
  },
};

/// v11 (Phase 18E maintenance, D-098): stars already paid for before a
/// campaign reset. No save before v11 was ever reset, so none.
Map<String, Object?> _v10ToV11(Map<String, Object?> json) {
  final progress = json['progress'];
  return {
    ...json,
    'progress': progress is Map<String, Object?>
        ? {...progress, 'rewardedStars': <String, Object?>{}}
        : progress,
  };
}

/// v12 (Phase 18F): the OVERCHARGE win streak. Earlier players start
/// without a streak; nothing else changes (rewarded stars, balances and
/// the attempt in progress are kept exactly).
Map<String, Object?> _v11ToV12(Map<String, Object?> json) => {
  ...json,
  'overcharge': const <String, Object?>{
    'streak': 0,
    'best': 0,
    'grantDay': null,
    'grantsToday': 0,
  },
};
