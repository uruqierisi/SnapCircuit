import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/player_state.dart';

/// The numbers the owner checks around a campaign reset (D-098): where
/// the campaign stands and what the player owns.
final class SaveSummary {
  const SaveSummary({
    required this.level,
    required this.stars,
    required this.completed,
    required this.coins,
    required this.boosters,
    required this.lives,
  });

  /// [player] at [nowMs]; lives are counted as the game would show them.
  factory SaveSummary.of(
    PlayerState player,
    EconomyConfig config, {
    required int nowMs,
  }) => SaveSummary(
    level: player.progress.unlockedLevel,
    stars: player.progress.totalStars,
    completed: player.progress.bestStars.length,
    coins: player.wallet.balance,
    boosters: {
      for (final type in BoosterType.values)
        type.code: player.inventory.count(type),
    },
    lives: player.refreshLives(config, nowMs: nowMs).lives.count,
  );

  /// Current campaign level.
  final int level;
  final int stars;

  /// Campaign levels with stars.
  final int completed;
  final int coins;

  /// Owned boosters by [BoosterType.code].
  final Map<String, int> boosters;
  final int lives;

  /// 1-based world of [level].
  int get world => CampaignStructure.worldOf(level) + 1;

  /// 1-based sector of [level] within its world.
  int get sector => CampaignStructure.sectorInWorld(level) + 1;

  /// Whether coins and every booster count match [other].
  bool sameInventory(SaveSummary other) =>
      coins == other.coins &&
      boosters.length == other.boosters.length &&
      boosters.entries.every((e) => other.boosters[e.key] == e.value);

  Map<String, Object?> toJson() => {
    'level': level,
    'stars': stars,
    'completed': completed,
    'coins': coins,
    'boosters': boosters,
    'lives': lives,
  };

  /// Reads a summary written by [toJson]; null when it is not one.
  static SaveSummary? fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final boosters = json['boosters'];
    final values = [
      json['level'],
      json['stars'],
      json['completed'],
      json['coins'],
      json['lives'],
    ];
    if (values.any((v) => v is! int) || boosters is! Map<String, Object?>) {
      return null;
    }
    if (boosters.values.any((v) => v is! int)) return null;
    return SaveSummary(
      level: values[0]! as int,
      stars: values[1]! as int,
      completed: values[2]! as int,
      coins: values[3]! as int,
      boosters: boosters.cast<String, int>(),
      lives: values[4]! as int,
    );
  }
}
