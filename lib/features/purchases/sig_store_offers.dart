import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/purchases/sig_power_deal_card.dart';
import 'package:snap_circuit/game/purchases/purchase_catalog.dart';
import 'package:snap_circuit/services/purchases/purchase_service.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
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
        for (final o in offers) ...[
          _MoneyRow(
            palette: p,
            offer: o,
            owned: owned.contains(o.product.id),
            enabled: enabled,
            onTap: () => onBuy(o.product),
          ),
          const SizedBox(height: 8),
        ],
        Align(
          alignment: Alignment.centerRight,
          child: SizedBox(
            width: 220,
            child: SigButton.secondary(
              palette: p,
              label: 'RESTORE PURCHASES',
              height: 44,
              onPressed: enabled ? onRestore : null,
            ),
          ),
        ),
      ],
    );
  }
}

class _MoneyRow extends StatelessWidget {
  const _MoneyRow({
    required this.palette,
    required this.offer,
    required this.owned,
    required this.enabled,
    required this.onTap,
  });

  final SignaturePalette palette;
  final SigMoneyOffer offer;
  final bool owned;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final product = offer.product;
    final title = product.removesAds ? 'Remove ads' : '${product.coins} coins';
    final detail = product.removesAds
        ? (owned
              ? 'Owned · no automatic ads'
              : 'No automatic ads. Rewarded ads stay optional.')
        : 'Added to your coins at once';
    return Semantics(
      container: true,
      label: '$title. $detail',
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(SigRadii.panel),
          border: Border.all(color: p.surfaceEdge, width: 1.5),
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: SigArt(
                size: 44,
                draw: (c) => product.removesAds
                    ? SigIcons.lock(c, p, p.accent)
                    : SigIcons.coin(c, p),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: SigType.body.copyWith(
                        color: p.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      detail,
                      style: SigType.label.copyWith(color: p.textMuted),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 112,
              child: Semantics(
                container: true,
                button: true,
                enabled: enabled && !owned,
                label: owned
                    ? '$title owned'
                    : 'Buy $title for ${offer.store.price}',
                excludeSemantics: true,
                child: SigButton(
                  palette: p,
                  label: owned ? 'OWNED' : offer.store.price,
                  height: 46,
                  onPressed: enabled && !owned ? onTap : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
