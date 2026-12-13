import 'package:snap_circuit/game/boosters/booster_inventory.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/progression/player_state.dart';

/// Paying rewards into a [PlayerState], shared by daily rewards and
/// Energy Crates. Coin payments carry a transaction id, so a retried
/// payment is applied once.
extension PlayerRewards on PlayerState {
  /// Credits [amount] coins under transaction [id] (and counts them as
  /// earned). A duplicate id changes nothing.
  PlayerState credit(String id, int amount, CoinReason reason, int nowMs) {
    final outcome = wallet.apply(
      CoinTransaction(id: id, amount: amount, reason: reason, atMs: nowMs),
    );
    if (outcome is! WalletApplied) return this;
    return copyWith(
      wallet: outcome.wallet,
      profile: profile.withStats(profile.stats.earned(amount)),
    );
  }

  /// Pays [reward]. A booster that would overflow the inventory cap is
  /// paid as its coin price instead (never lost).
  PlayerState grant(
    DailyReward reward,
    String id,
    CoinReason reason,
    EconomyConfig config,
    int nowMs,
  ) {
    switch (reward) {
      case DailyCoins(:final amount):
        return credit(id, amount, reason, nowMs);
      case DailyBooster(:final booster, :final count):
        if (inventory.count(booster) + count <= BoosterInventory.maxPerType) {
          return copyWith(inventory: inventory.add(booster, count));
        }
        return credit(id, config.boosterCost(booster) * count, reason, nowMs);
    }
  }
}
