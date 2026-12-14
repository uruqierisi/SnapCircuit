import 'package:snap_circuit/game/cosmetics/cosmetic_catalog.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/progression/player_state.dart';

/// Where one cosmetic stands for the player.
enum CosmeticStatus {
  /// Its level (or world) is not reached yet.
  locked,

  /// Can be bought.
  available,

  /// Bought, not equipped.
  owned,

  /// Bought and in use.
  equipped,
}

/// Looks shop rules (Phase 17.9, D-073). Every item is bought once at its
/// listed price under transaction id `cosmetic:<id>`: the purchase and the
/// ownership are one state change, so a doubled tap, a retry or a replayed
/// command charges once. Cosmetics never change gameplay.
extension PlayerCosmetics on PlayerState {
  CosmeticStatus cosmeticStatus(CosmeticItem item) {
    if (cosmetics.isEquipped(item.id)) return CosmeticStatus.equipped;
    if (cosmetics.owns(item.id)) return CosmeticStatus.owned;
    return progress.unlockedLevel >= item.unlockLevel
        ? CosmeticStatus.available
        : CosmeticStatus.locked;
  }

  /// Buys [item] and equips it in its slot.
  PlayerOutcome buyCosmetic(CosmeticItem item, {required int nowMs}) {
    if (CosmeticCatalog.byId(item.id) == null) {
      return const PlayerRejected(PlayerRejection.cosmeticLocked);
    }
    switch (cosmeticStatus(item)) {
      case CosmeticStatus.locked:
        return const PlayerRejected(PlayerRejection.cosmeticLocked);
      case CosmeticStatus.owned || CosmeticStatus.equipped:
        return const PlayerRejected(PlayerRejection.cosmeticOwned);
      case CosmeticStatus.available:
        break;
    }
    final outcome = wallet.apply(
      CoinTransaction(
        id: 'cosmetic:${item.id}',
        amount: -item.price,
        reason: CoinReason.cosmeticPurchase,
        atMs: nowMs,
      ),
    );
    return switch (outcome) {
      WalletApplied(:final wallet) => PlayerUpdated(
        copyWith(
          wallet: wallet,
          cosmetics: cosmetics.copyWith(
            owned: {...cosmetics.owned, item.id},
            equipped: {...cosmetics.equipped, item.category: item.id},
          ),
        ),
      ),
      WalletDuplicate() => const PlayerRejected(PlayerRejection.cosmeticOwned),
      WalletInsufficient() => const PlayerRejected(
        PlayerRejection.cosmeticUnaffordable,
      ),
    };
  }

  /// Puts owned [item] in its slot (replacing what was there).
  PlayerOutcome equipCosmetic(CosmeticItem item) {
    if (!cosmetics.owns(item.id)) {
      return const PlayerRejected(PlayerRejection.cosmeticNotOwned);
    }
    if (cosmetics.equippedIn(item.category) == item.id) {
      return PlayerUpdated(this);
    }
    return PlayerUpdated(
      copyWith(
        cosmetics: cosmetics.copyWith(
          equipped: {...cosmetics.equipped, item.category: item.id},
        ),
      ),
    );
  }

  /// Empties [category]'s slot: the free default look returns.
  PlayerOutcome unequipCosmetic(CosmeticCategory category) {
    if (cosmetics.equippedIn(category) == null) return PlayerUpdated(this);
    return PlayerUpdated(
      copyWith(
        cosmetics: cosmetics.copyWith(
          equipped: {...cosmetics.equipped}..remove(category),
        ),
      ),
    );
  }

  /// The equipped item of [category], if any.
  CosmeticItem? equippedCosmetic(CosmeticCategory category) =>
      switch (cosmetics.equippedIn(category)) {
        final id? => CosmeticCatalog.byId(id),
        null => null,
      };
}
