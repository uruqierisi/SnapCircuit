import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/cosmetics/cosmetic_catalog.dart';
import 'package:snap_circuit/game/cosmetics/cosmetics_state.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/progression/player_cosmetics.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';

/// Phase 17.9 Looks shop (D-073): the owner-approved 48 coin-only items.
void main() {
  PlayerState player({required int level, required int coins}) {
    final p = PlayerState.initial(EconomyConfig.standard, nowMs: 0);
    return p.copyWith(
      progress: ProgressState(unlockedLevel: level, bestStars: const {}),
      wallet: Wallet(balance: coins),
    );
  }

  PlayerState updated(PlayerOutcome o) => switch (o) {
    PlayerUpdated(:final state) => state,
    PlayerRejected(:final reason) => throw StateError('$reason'),
  };

  PlayerRejection? rejection(PlayerOutcome o) => switch (o) {
    PlayerUpdated() => null,
    PlayerRejected(:final reason) => reason,
  };

  group('catalog', () {
    test('matches the approved table: 48 items, 130,400 coins', () {
      expect(CosmeticCatalog.all, hasLength(48));
      expect(CosmeticCatalog.totalPrice, 130400);
      final counts = {
        for (final c in CosmeticCategory.values)
          c: CosmeticCatalog.of(c).length,
      };
      expect(counts, {
        CosmeticCategory.frame: 10,
        CosmeticCategory.palette: 8,
        CosmeticCategory.board: 6,
        CosmeticCategory.victory: 4,
        CosmeticCategory.world: 20,
      });
      expect(
        {for (final c in CosmeticCategory.values) c: c.price},
        {
          CosmeticCategory.frame: 500,
          CosmeticCategory.palette: 800,
          CosmeticCategory.board: 1500,
          CosmeticCategory.victory: 2500,
          CosmeticCategory.world: 5000,
        },
      );
    });

    test('ids are unique and world skins follow the world devices', () {
      final ids = CosmeticCatalog.all.map((i) => i.id).toSet();
      expect(ids, hasLength(48));
      for (final (w, skin) in CosmeticCatalog.worlds.indexed) {
        expect(skin.world, w);
        expect(skin.device?.world, w);
        expect(skin.unlockLevel, w * 500 + 1);
        expect(skin.name, '${skin.device?.label} Lab');
      }
    });
  });

  group('buying', () {
    final frame = CosmeticCatalog.frames.first;

    test('pays the listed price once, owns and equips the item', () {
      final p = player(level: 20, coins: 1200);
      final bought = updated(p.buyCosmetic(frame, nowMs: 5));
      expect(bought.wallet.balance, 700);
      expect(bought.cosmeticStatus(frame), CosmeticStatus.equipped);
      expect(bought.wallet.hasApplied('cosmetic:${frame.id}'), isTrue);
      // A doubled tap or replayed command charges nothing more.
      expect(
        rejection(bought.buyCosmetic(frame, nowMs: 6)),
        PlayerRejection.cosmeticOwned,
      );
      expect(bought.progress, p.progress);
      expect(bought.inventory, p.inventory);
      expect(bought.lives, p.lives);
    });

    test('refuses locked levels, locked worlds and short balances', () {
      expect(
        rejection(player(level: 19, coins: 9999).buyCosmetic(frame, nowMs: 1)),
        PlayerRejection.cosmeticLocked,
      );
      final world2 = CosmeticCatalog.worlds[1];
      expect(
        rejection(
          player(level: 500, coins: 9999).buyCosmetic(world2, nowMs: 1),
        ),
        PlayerRejection.cosmeticLocked,
      );
      expect(
        player(level: 501, coins: 9999).cosmeticStatus(world2),
        CosmeticStatus.available,
      );
      final poor = player(level: 20, coins: 499);
      expect(
        rejection(poor.buyCosmetic(frame, nowMs: 1)),
        PlayerRejection.cosmeticUnaffordable,
      );
    });

    test('an already applied transaction id never charges twice', () {
      final p = player(level: 20, coins: 900).copyWith(
        wallet: Wallet(balance: 900, appliedIds: ['cosmetic:${frame.id}']),
      );
      expect(
        rejection(p.buyCosmetic(frame, nowMs: 1)),
        PlayerRejection.cosmeticOwned,
      );
    });
  });

  group('equipping', () {
    test('equip swaps within a slot; unequip restores the default', () {
      final [a, b, ...] = CosmeticCatalog.palettes;
      var p = player(level: 60, coins: 5000);
      p = updated(p.buyCosmetic(a, nowMs: 1));
      p = updated(p.buyCosmetic(b, nowMs: 2));
      expect(p.equippedCosmetic(CosmeticCategory.palette), b);
      p = updated(p.equipCosmetic(a));
      expect(p.cosmeticStatus(a), CosmeticStatus.equipped);
      expect(p.cosmeticStatus(b), CosmeticStatus.owned);
      p = updated(p.unequipCosmetic(CosmeticCategory.palette));
      expect(p.equippedCosmetic(CosmeticCategory.palette), isNull);
      expect(p.cosmetics.owned, {a.id, b.id});
      expect(p.wallet.balance, 5000 - 1600);
    });

    test('only owned items can be equipped', () {
      final p = player(level: 300, coins: 0);
      expect(
        rejection(p.equipCosmetic(CosmeticCatalog.victories.first)),
        PlayerRejection.cosmeticNotOwned,
      );
    });

    test('state round-trips through JSON', () {
      final s = CosmeticsState(
        owned: {'frame.gold', 'world.3'},
        equipped: {CosmeticCategory.world: 'world.3'},
      );
      expect(CosmeticsState.fromJson(s.toJson()), s);
    });
  });
}
