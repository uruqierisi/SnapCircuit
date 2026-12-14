import 'package:snap_circuit/game/progression/device_roster.dart';

/// Lifetime counters shown on the Player Profile (Phase 8, D-059). They
/// only ever grow, and are updated in the same state change as the event
/// they count, so they can never disagree with the wallet or progress.
final class PlayerStats {
  const PlayerStats({
    this.wins = 0,
    this.failures = 0,
    this.coinsEarned = 0,
    this.coinsSpent = 0,
    this.boostersUsed = 0,
    this.purchases = 0,
  });

  static const PlayerStats zero = PlayerStats();

  final int wins;

  /// Attempts finalised as failures (each cost a life).
  final int failures;

  /// Coins credited after the starting balance.
  final int coinsEarned;
  final int coinsSpent;
  final int boostersUsed;

  /// Energy Store purchases; also numbers their transaction ids.
  final int purchases;

  PlayerStats won(int coins) =>
      _with(wins: wins + 1, coinsEarned: coinsEarned + coins);

  PlayerStats failed() => _with(failures: failures + 1);

  PlayerStats earned(int coins) => _with(coinsEarned: coinsEarned + coins);

  PlayerStats spent(int coins) => _with(coinsSpent: coinsSpent + coins);

  PlayerStats usedBooster({int coins = 0}) =>
      _with(boostersUsed: boostersUsed + 1, coinsSpent: coinsSpent + coins);

  PlayerStats bought(int coins) =>
      _with(purchases: purchases + 1, coinsSpent: coinsSpent + coins);

  PlayerStats _with({
    int? wins,
    int? failures,
    int? coinsEarned,
    int? coinsSpent,
    int? boostersUsed,
    int? purchases,
  }) => PlayerStats(
    wins: wins ?? this.wins,
    failures: failures ?? this.failures,
    coinsEarned: coinsEarned ?? this.coinsEarned,
    coinsSpent: coinsSpent ?? this.coinsSpent,
    boostersUsed: boostersUsed ?? this.boostersUsed,
    purchases: purchases ?? this.purchases,
  );

  static const Set<String> keys = {
    'wins',
    'failures',
    'coinsEarned',
    'coinsSpent',
    'boostersUsed',
    'purchases',
  };

  Map<String, Object?> toJson() => {
    'wins': wins,
    'failures': failures,
    'coinsEarned': coinsEarned,
    'coinsSpent': coinsSpent,
    'boostersUsed': boostersUsed,
    'purchases': purchases,
  };

  /// Strict: exactly [keys], each a non-negative integer.
  static PlayerStats fromJson(Map<String, Object?> json) {
    if (json.keys.toSet().difference(keys).isNotEmpty ||
        keys.difference(json.keys.toSet()).isNotEmpty) {
      throw FormatException('stats keys must be $keys', json.keys.toString());
    }
    int read(String key) {
      final v = json[key];
      if (v is! int || v < 0) {
        throw FormatException('stats.$key must be a non-negative integer', v);
      }
      return v;
    }

    return PlayerStats(
      wins: read('wins'),
      failures: read('failures'),
      coinsEarned: read('coinsEarned'),
      coinsSpent: read('coinsSpent'),
      boostersUsed: read('boostersUsed'),
      purchases: read('purchases'),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PlayerStats &&
      other.wins == wins &&
      other.failures == failures &&
      other.coinsEarned == coinsEarned &&
      other.coinsSpent == coinsSpent &&
      other.boostersUsed == boostersUsed &&
      other.purchases == purchases;

  @override
  int get hashCode => Object.hash(
    wins,
    failures,
    coinsEarned,
    coinsSpent,
    boostersUsed,
    purchases,
  );
}

/// The player's profile: a badge chosen from earned devices (cosmetic,
/// GDD §13) and the lifetime [stats]. No name or personal data is kept.
final class PlayerProfile {
  const PlayerProfile({this.badge, this.stats = PlayerStats.zero});

  static const PlayerProfile empty = PlayerProfile();

  /// The collected device shown as the profile badge; null shows the
  /// power source (always available).
  final DeviceModel? badge;
  final PlayerStats stats;

  PlayerProfile withStats(PlayerStats next) =>
      PlayerProfile(badge: badge, stats: next);

  PlayerProfile withBadge(DeviceModel? next) =>
      PlayerProfile(badge: next, stats: stats);

  Map<String, Object?> toJson() => {
    'badge': badge?.name,
    'stats': stats.toJson(),
  };

  /// Strict: exactly `badge` (a collectable device name or null) and
  /// `stats`.
  static PlayerProfile fromJson(Map<String, Object?> json) {
    const keys = {'badge', 'stats'};
    if (json.length != keys.length || !json.keys.toSet().containsAll(keys)) {
      throw FormatException('profile keys must be $keys', json.keys.toString());
    }
    final badge = json['badge'];
    final stats = json['stats'];
    if (stats is! Map<String, Object?>) {
      throw FormatException('profile.stats must be an object', stats);
    }
    return PlayerProfile(
      badge: switch (badge) {
        null => null,
        final String name => _device(name),
        _ => throw FormatException('profile.badge must be text', badge),
      },
      stats: PlayerStats.fromJson(stats),
    );
  }

  static DeviceModel _device(String name) {
    for (final d in DeviceModel.collectable) {
      if (d.name == name) return d;
    }
    throw FormatException('Unknown badge device', name);
  }

  @override
  bool operator ==(Object other) =>
      other is PlayerProfile && other.badge == badge && other.stats == stats;

  @override
  int get hashCode => Object.hash(badge, stats);
}

/// A title earned from total stars (cosmetic, original names). The first
/// six span the original 100 levels (300 stars); the rest span the
/// 10,000-level campaign (Phase 16, D-070), so the title keeps advancing.
enum PlayerRank {
  apprentice('Apprentice', 0),
  technician('Technician', 30),
  engineer('Engineer', 90),
  seniorEngineer('Senior Engineer', 160),
  masterElectrician('Master Electrician', 240),
  gridArchitect('Grid Architect', 300),
  powerDirector('Power Director', 1200),
  networkCommander('Network Commander', 3000),
  gridLegend('Grid Legend', 7500),
  voltageMaster('Voltage Master', 15000),
  circuitSovereign('Circuit Sovereign', 24000);

  const PlayerRank(this.title, this.stars);

  final String title;

  /// Total stars needed.
  final int stars;

  static PlayerRank forStars(int total) {
    var rank = apprentice;
    for (final r in values) {
      if (total >= r.stars) rank = r;
    }
    return rank;
  }

  /// The next rank, or null at the top.
  PlayerRank? get next => index + 1 < values.length ? values[index + 1] : null;
}
