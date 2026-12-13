import 'package:snap_circuit/game/boosters/booster_inventory.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';

/// Whether a store item can be bought now, and if not, why.
enum StoreAvailability {
  available,

  /// The booster in the pack is not unlocked in the campaign yet.
  locked,
  unaffordable,

  /// The pack would take the inventory past its cap.
  full,
}

/// Energy Store and profile actions (Phase 8, D-059): coin-priced packs,
/// lives refill and the profile badge. Each is one state change: the
/// coins, the goods and the counters move together, under a transaction
/// id numbered by the purchase count, so a purchase applies exactly once.
extension PlayerStore on PlayerState {
  StoreAvailability packAvailability(StorePack pack, EconomyConfig config) {
    final unlockAt = config.boosterUnlockLevels[pack.booster] ?? 1;
    if (progress.unlockedLevel < unlockAt) return StoreAvailability.locked;
    final owned = inventory.count(pack.booster);
    if (owned + pack.count > BoosterInventory.maxPerType) {
      return StoreAvailability.full;
    }
    if (wallet.balance < pack.price) return StoreAvailability.unaffordable;
    return StoreAvailability.available;
  }

  /// Buys [pack] into the inventory.
  PlayerOutcome buyPack(
    StorePack pack,
    EconomyConfig config, {
    required int nowMs,
  }) {
    switch (packAvailability(pack, config)) {
      case StoreAvailability.locked:
        return const PlayerRejected(PlayerRejection.boosterLocked);
      case StoreAvailability.full:
        return const PlayerRejected(PlayerRejection.inventoryFull);
      case StoreAvailability.unaffordable:
        return const PlayerRejected(PlayerRejection.boosterUnaffordable);
      case StoreAvailability.available:
        break;
    }
    final paid = _pay('store:${pack.id}', pack.price, nowMs);
    if (paid == null) {
      return const PlayerRejected(PlayerRejection.boosterUnaffordable);
    }
    return PlayerUpdated(
      copyWith(
        wallet: paid,
        inventory: inventory.add(pack.booster, pack.count),
        profile: profile.withStats(profile.stats.bought(pack.price)),
      ),
    );
  }

  /// Refills lives to the maximum for [EconomyConfig.refillLivesCost]
  /// (GDD §8, §11); refused while lives are already full.
  PlayerOutcome refillLives(EconomyConfig config, {required int nowMs}) {
    final refreshed = refreshLives(config, nowMs: nowMs);
    if (refreshed.lives.count >= config.maxLives) {
      return const PlayerRejected(PlayerRejection.livesFull);
    }
    final paid = _pay('store:lives', config.refillLivesCost, nowMs);
    if (paid == null) {
      return const PlayerRejected(PlayerRejection.boosterUnaffordable);
    }
    return PlayerUpdated(
      refreshed.copyWith(
        wallet: paid,
        lives: refreshed.lives.refill(config.maxLives),
        profile: profile.withStats(
          profile.stats.bought(config.refillLivesCost),
        ),
      ),
    );
  }

  /// Shows collected [device] (or the power source for null) as the
  /// profile badge. Cosmetic; free.
  PlayerOutcome setBadge(DeviceModel? device, Campaign campaign) {
    if (device != null &&
        !ProgressView.of(progress, campaign).isRevealed(device)) {
      return const PlayerRejected(PlayerRejection.badgeLocked);
    }
    return PlayerUpdated(copyWith(profile: profile.withBadge(device)));
  }

  /// The paid wallet, or null when [price] is not affordable.
  Wallet? _pay(String item, int price, int nowMs) {
    final outcome = wallet.apply(
      CoinTransaction(
        id: '$item:${profile.stats.purchases}',
        amount: -price,
        reason: CoinReason.storePurchase,
        atMs: nowMs,
      ),
    );
    return outcome is WalletApplied ? outcome.wallet : null;
  }
}
