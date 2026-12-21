import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';

/// One-time owner campaign reset (Phase 18E maintenance, D-098).
///
/// Only campaign progression changes: the current level, best stars,
/// campaign milestone celebrations and a campaign attempt in progress.
/// Coins, boosters, lives and their timers, purchases, cosmetics, daily
/// rewards, Power Spin, POWER CHARGE, events and crates, Journey Rewards
/// claims and lifetime statistics are kept exactly. The attempt counter
/// is kept too, so every later transaction id stays unique.
///
/// Stars already paid for move into [ProgressState.rewardedStars], so a
/// replay never pays a first-clear reward twice.
abstract final class CampaignReset {
  /// Save parts that must be identical before and after a reset.
  static const List<String> preservedParts = [
    'wallet',
    'lives',
    'inventory',
    'profile',
    'daily',
    'events',
    'ads',
    'purchases',
    'rewards',
    'cosmetics',
    'overcharge',
  ];

  /// [player] with its campaign restarted from level 1.
  static PlayerState apply(PlayerState player) {
    final p = player.progress;
    final rewarded = <String, int>{...p.rewardedStars};
    for (final MapEntry(:key, :value) in p.bestStars.entries) {
      if (value > (rewarded[key] ?? 0)) rewarded[key] = value;
    }
    final active = player.active;
    final keepActive = active != null && DailyIds.dayOf(active.levelId) != null;
    return PlayerState(
      progress: ProgressState(
        unlockedLevel: 1,
        attemptCounter: p.attemptCounter,
        rewardedStars: rewarded,
      ),
      wallet: player.wallet,
      lives: player.lives,
      // A campaign attempt belongs to the old run; leaving it costs
      // nothing. A daily challenge attempt is not campaign progress.
      active: keepActive ? active : null,
      inventory: player.inventory,
      profile: player.profile,
      daily: player.daily,
      events: player.events,
      ads: player.ads,
      // Campaign celebrations replay on the new run (they pay nothing);
      // power event celebrations stay presented.
      celebrated: {
        for (final key in player.celebrated)
          if (key.startsWith('event:')) key,
      },
      purchases: player.purchases,
      rewards: player.rewards,
      cosmetics: player.cosmetics,
      overcharge: player.overcharge,
    );
  }

  /// Whether [player]'s campaign is at its very start.
  static bool isAtStart(PlayerState player) =>
      player.progress.unlockedLevel == 1 && player.progress.bestStars.isEmpty;

  /// Names of what changed between [before] and [after] that a reset must
  /// keep; empty when the reset preserved everything it should.
  static List<String> violations(PlayerState before, PlayerState after) {
    final a = SaveCodec.encode(before);
    final b = SaveCodec.encode(after);
    return [
      for (final part in preservedParts)
        if (!_same(a[part], b[part])) part,
      if (before.progress.attemptCounter != after.progress.attemptCounter)
        'progress.attemptCounter',
      for (final MapEntry(:key, :value) in before.progress.bestStars.entries)
        if (after.progress.rewardBaseline(key) < value)
          'progress.rewardedStars.$key',
      for (final key in before.celebrated)
        if (key.startsWith('event:') && !after.celebrated.contains(key))
          'celebrated.$key',
    ];
  }

  static bool _same(Object? a, Object? b) {
    if (a is Map && b is Map) {
      return a.length == b.length &&
          a.keys.every((k) => b.containsKey(k) && _same(a[k], b[k]));
    }
    if (a is List && b is List) {
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (!_same(a[i], b[i])) return false;
      }
      return true;
    }
    return a == b;
  }
}
