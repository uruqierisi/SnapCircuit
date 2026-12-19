import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/progression/player_state.dart';

/// One thing a player received, for presentation.
sealed class RewardLine {
  const RewardLine(this.amount);

  /// How many (coins, lives or boosters); always positive.
  final int amount;
}

final class CoinsLine extends RewardLine {
  const CoinsLine(super.amount);
}

final class LivesLine extends RewardLine {
  const LivesLine(super.amount);
}

final class BoosterLine extends RewardLine {
  const BoosterLine(this.booster, super.amount);
  final BoosterType booster;
}

/// What a grant actually changed (Phase 18B): the difference between the
/// saved player state before and after it. Reward screens present this,
/// never the nominal contents, so a booster paid as coins (full
/// inventory), a lives prize paid as coins (lives full) or 26 journey
/// rewards claimed at once are always shown exactly as saved.
final class RewardDelta {
  RewardDelta({
    this.coins = 0,
    this.lives = 0,
    Map<BoosterType, int> boosters = const {},
  }) : boosters = Map.unmodifiable({
         for (final e in boosters.entries)
           if (e.value != 0) e.key: e.value,
       });

  factory RewardDelta.between(PlayerState before, PlayerState after) =>
      RewardDelta(
        coins: after.wallet.balance - before.wallet.balance,
        lives: after.lives.count - before.lives.count,
        boosters: {
          for (final t in BoosterType.values)
            t: after.inventory.count(t) - before.inventory.count(t),
        },
      );

  /// Signed coin change (negative when coins were spent).
  final int coins;

  /// Signed life change.
  final int lives;

  /// Signed booster changes; zero entries are dropped.
  final Map<BoosterType, int> boosters;

  /// Coins spent (0 when none).
  int get spent => coins < 0 ? -coins : 0;

  /// What was received, in a stable order: coins, lives, then boosters in
  /// [BoosterType] order. Losses are not listed.
  List<RewardLine> get gains => List.unmodifiable([
    if (coins > 0) CoinsLine(coins),
    if (lives > 0) LivesLine(lives),
    for (final t in BoosterType.values)
      if ((boosters[t] ?? 0) > 0) BoosterLine(t, boosters[t] ?? 0),
  ]);

  bool get isEmpty => gains.isEmpty;

  /// Total items received, counting coins as one item (sizes the show).
  int get itemCount => gains.length;
}
