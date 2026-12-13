import 'package:snap_circuit/game/boosters/booster_type.dart';

/// One step of the daily reward cycle (GDD §14).
sealed class DailyReward {
  const DailyReward();
}

/// A coin reward.
final class DailyCoins extends DailyReward {
  const DailyCoins(this.amount);
  final int amount;

  @override
  bool operator ==(Object other) =>
      other is DailyCoins && other.amount == amount;

  @override
  int get hashCode => amount.hashCode;

  @override
  String toString() => 'DailyCoins($amount)';
}

/// A booster reward, added to the inventory.
final class DailyBooster extends DailyReward {
  const DailyBooster(this.booster, [this.count = 1]);
  final BoosterType booster;
  final int count;

  @override
  bool operator ==(Object other) =>
      other is DailyBooster && other.booster == booster && other.count == count;

  @override
  int get hashCode => Object.hash(booster, count);

  @override
  String toString() => 'DailyBooster(${booster.name} × $count)';
}
