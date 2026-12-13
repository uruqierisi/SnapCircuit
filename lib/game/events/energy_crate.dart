import 'package:snap_circuit/game/economy/daily_reward.dart';

/// How rich an Energy Crate is; drives only its look.
enum CrateTier { spark, charge, surge }

/// An Energy Crate (Phase 10, D-063): an original electrical reward
/// container with **fixed, published contents**. The player sees exactly
/// what is inside before opening it; nothing is random and nothing is
/// sold (no paid or randomised reward mechanics).
final class EnergyCrate {
  const EnergyCrate(this.tier, this.contents);

  final CrateTier tier;

  /// Paid in order when the crate is opened. A booster that would overflow
  /// the inventory is paid as its coin price instead, like daily rewards.
  final List<DailyReward> contents;

  /// Total coins inside (boosters excluded).
  int get coins =>
      contents.fold(0, (sum, r) => sum + (r is DailyCoins ? r.amount : 0));

  @override
  bool operator ==(Object other) =>
      other is EnergyCrate &&
      other.tier == tier &&
      other.contents.length == contents.length &&
      [
        for (var i = 0; i < contents.length; i++)
          other.contents[i] == contents[i],
      ].every((same) => same);

  @override
  int get hashCode => Object.hash(tier, Object.hashAll(contents));
}
