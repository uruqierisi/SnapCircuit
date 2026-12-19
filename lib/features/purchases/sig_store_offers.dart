import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/purchases/sig_power_deal_card.dart';
import 'package:snap_circuit/features/purchases/sig_remove_ads_card.dart';
import 'package:snap_circuit/features/rewards/reward_art.dart';
import 'package:snap_circuit/features/store/sig_product_card.dart';
import 'package:snap_circuit/features/store/sig_store.dart';
import 'package:snap_circuit/game/purchases/purchase_catalog.dart';
import 'package:snap_circuit/services/purchases/purchase_service.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// One real-money offer: what the game delivers, and the store's price.
typedef SigMoneyOffer = ({PurchaseProduct product, StoreProduct store});

/// The Power Deal on now (Phase 17, D-072) and the real time left.
typedef SigPowerDeal = ({SigMoneyOffer offer, String title, Duration endsIn});

/// The real-money part of the Energy Store (Phase 12, D-066). Shown only
/// when a store is available; prices are the store's localized text.
class SigStoreOffers extends StatelessWidget {
  const SigStoreOffers({
    required this.palette,
    required this.offers,
    required this.owned,
    required this.enabled,
    required this.onBuy,
    required this.onRestore,
    this.deal,
    this.testStore = false,
    super.key,
  });

  /// The featured limited-time bundle, if its window is on.
  final SigPowerDeal? deal;

  /// The debug test store: labelled so it is never mistaken for a sale.
  final bool testStore;

  final SignaturePalette palette;
  final List<SigMoneyOffer> offers;

  /// Owned non-consumable product ids.
  final Set<String> owned;
  final bool enabled;
  final ValueChanged<PurchaseProduct> onBuy;
  final VoidCallback onRestore;

  /// A coin pack's art by value: a pile, an open power canister, a
  /// reinforced chest, an overflowing reactor (Phase 18C).
  static String coinArt(int coins) => coins <= 600
      ? ArtAssets.reward('coin_pile')
      : coins <= 1500
      ? ArtAssets.store('coin_canister')
      : coins <= 3500
      ? ArtAssets.store('coin_chest')
      : ArtAssets.store('coin_reactor');

  Widget _pack(SignaturePalette p, SigMoneyOffer o, bool isOwned) {
    final product = o.product;
    final title = '${product.coins} coins';
    return SigProductCard(
      palette: p,
      art: Image(
        image: ResizeImage(
          AssetImage(coinArt(product.coins)),
          width: RewardArt.decode,
        ),
        width: 72,
        height: 72,
        filterQuality: FilterQuality.medium,
      ),
      title: title,
      detail: 'Added at once',
      price: o.store.price,
      coinPrice: false,
      buyLabel: 'Buy $title for ${o.store.price}',
      action: isOwned ? 'OWNED' : null,
      enabled: enabled && !isOwned,
      highlight: product.coins >= 3000,
      onTap: () => onBuy(product),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (deal case final d?) ...[
          SigPowerDealCard(
            palette: p,
            deal: d,
            testStore: testStore,
            enabled: enabled,
            onTap: () => onBuy(d.offer.product),
          ),
          const SizedBox(height: 14),
        ],
        SigHeading(palette: p, text: 'ENERGY PACKS'),
        const SizedBox(height: 8),
        SigProductGrid(
          children: [
            for (final o in offers)
              if (!o.product.removesAds)
                _pack(p, o, owned.contains(o.product.id)),
          ],
        ),
        const SizedBox(height: 12),
        // Remove Ads gets a full-width card with Restore beneath it; with
        // no such product on sale, Restore stands alone.
        if (offers.where((o) => o.product.removesAds).firstOrNull
            case final ads?)
          SigRemoveAdsCard(
            palette: p,
            price: ads.store.price,
            owned: owned.contains(ads.product.id),
            enabled: enabled,
            onBuy: () => onBuy(ads.product),
            onRestore: onRestore,
          )
        else
          SigButton.secondary(
            palette: p,
            label: 'RESTORE PURCHASES',
            height: 44,
            onPressed: enabled ? onRestore : null,
          ),
      ],
    );
  }
}
