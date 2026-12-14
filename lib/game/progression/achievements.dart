import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/game/progression/emblems.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';

/// Medal tiers, in order.
enum AchievementTier { none, bronze, silver, gold }

/// What an achievement measures.
enum AchievementMetric {
  levels,
  perfect,
  stars,
  devices,
  emblems,
  wins,
  spins,
  looks,
}

/// One long-term goal with three medal tiers (Phase 17.7, D-073).
final class Achievement {
  const Achievement(this.id, this.title, this.unit, this.metric, this.goals);

  final String id;
  final String title;

  /// What the number counts, e.g. "levels completed".
  final String unit;
  final AchievementMetric metric;

  /// Bronze, silver and gold goals, ascending.
  final List<int> goals;
}

/// Where the player stands on one achievement.
typedef AchievementStatus = ({
  Achievement achievement,
  int value,
  AchievementTier tier,

  /// The next goal, or null when gold is reached.
  int? next,
});

/// Achievements are derived from the save, like emblems: nothing new is
/// stored, nothing is paid, and nothing can be bought. Lifetime numbers
/// (wins) count from the version that introduced them (Phase 8), and the
/// screen says so; no history is invented.
abstract final class Achievements {
  static const List<Achievement> all = [
    Achievement(
      'runner',
      'Circuit Runner',
      'levels completed',
      AchievementMetric.levels,
      [25, 250, 2500],
    ),
    Achievement(
      'perfect',
      'Perfectionist',
      '3-star levels',
      AchievementMetric.perfect,
      [10, 100, 1000],
    ),
    Achievement('stars', 'Star Collector', 'stars', AchievementMetric.stars, [
      100,
      1000,
      10000,
    ]),
    Achievement(
      'devices',
      'Device Collector',
      'devices collected',
      AchievementMetric.devices,
      [5, 15, 30],
    ),
    Achievement(
      'worlds',
      'World Powerer',
      'emblems earned',
      AchievementMetric.emblems,
      [1, 5, 20],
    ),
    Achievement('wins', 'Spark Veteran', 'wins', AchievementMetric.wins, [
      50,
      500,
      5000,
    ]),
    Achievement(
      'spins',
      'Lucky Spinner',
      'Power Spins',
      AchievementMetric.spins,
      [7, 30, 100],
    ),
    Achievement(
      'looks',
      'Style Maker',
      'looks owned',
      AchievementMetric.looks,
      [1, 10, 48],
    ),
  ];

  static int valueOf(
    AchievementMetric metric,
    PlayerState player,
    ProgressView view,
  ) => switch (metric) {
    AchievementMetric.levels => view.completedLevels,
    AchievementMetric.perfect => view.perfectLevels,
    AchievementMetric.stars => view.totalStars,
    AchievementMetric.devices =>
      DeviceModel.collectable.where(view.isRevealed).length,
    AchievementMetric.emblems => Emblems.earned(view).length,
    AchievementMetric.wins => player.profile.stats.wins,
    AchievementMetric.spins => player.rewards.spin.spins,
    AchievementMetric.looks => player.cosmetics.owned.length,
  };

  static AchievementStatus statusOf(
    Achievement a,
    PlayerState player,
    ProgressView view,
  ) {
    final value = valueOf(a.metric, player, view);
    final reached = a.goals.where((g) => value >= g).length;
    return (
      achievement: a,
      value: value,
      tier: AchievementTier.values[reached],
      next: reached < a.goals.length ? a.goals[reached] : null,
    );
  }

  static List<AchievementStatus> of(PlayerState player, ProgressView view) => [
    for (final a in all) statusOf(a, player, view),
  ];

  /// Medals earned across every achievement (gold counts three).
  static int medals(List<AchievementStatus> statuses) =>
      statuses.fold(0, (sum, s) => sum + s.tier.index);

  static int get maxMedals => all.length * 3;
}
