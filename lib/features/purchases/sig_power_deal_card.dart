import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/purchases/sig_store_offers.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// The featured Power Deal (Phase 17, D-072): what it contains, the
/// store's own price, and the real time left in its window. No crossed-out
/// prices, no percentages, no "free". In the debug test store it carries a
/// TEST STORE label.
class SigPowerDealCard extends StatelessWidget {
  const SigPowerDealCard({
    required this.palette,
    required this.deal,
    required this.testStore,
    required this.enabled,
    required this.onTap,
    super.key,
  });

  final SignaturePalette palette;
  final SigPowerDeal deal;
  final bool testStore;
  final bool enabled;
  final VoidCallback onTap;

  /// The bundle's art: the Surge Bundle has its own; any other deal
  /// shows the coin art for its size, so no bundle looks like another.
  static String art(String productId, int coins) =>
      productId == 'deal_surge_bundle'
      ? ArtAssets.store('surge_bundle')
      : SigStoreOffers.coinArt(coins);

  /// "2D 05H" or "05H 12M": coarse, so the card never ticks anxiously.
  static String left(Duration d) {
    String two(int v) => v.toString().padLeft(2, '0');
    if (d.inDays > 0) return '${d.inDays}D ${two(d.inHours % 24)}H';
    return '${two(d.inHours)}H ${two(d.inMinutes % 60)}M';
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final coins = deal.offer.product.coins;
    final price = deal.offer.store.price;
    final ends = left(deal.endsIn);
    // The banner is a lit night display in both themes.
    const ink = SignaturePalette.darkMode;
    return Semantics(
      container: true,
      label:
          'Power deal${testStore ? ', test store' : ''}. ${deal.title}: '
          '$coins coins. Offer ends in $ends.',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(SigRadii.panel),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [ink.surfaceHigh, ink.backgroundTop],
            ),
            borderRadius: BorderRadius.circular(SigRadii.panel),
            border: Border.all(color: ink.gold, width: 2),
          ),
          child: Stack(
            children: [
              // A gold light behind the bundle.
              Positioned(
                left: -40,
                top: -30,
                width: 200,
                height: 200,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        ink.gold.withValues(alpha: 0.35),
                        ink.gold.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 12, 12),
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: Image(
                        image: ResizeImage(
                          AssetImage(art(deal.offer.product.id, coins)),
                          width: 320,
                        ),
                        width: 104,
                        height: 104,
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ExcludeSemantics(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'POWER DEAL',
                                  style: SigType.label.copyWith(
                                    color: ink.gold,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                if (testStore)
                                  _Tag(palette: p, text: 'TEST STORE'),
                              ],
                            ),
                          ),
                          ExcludeSemantics(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                deal.title.toUpperCase(),
                                style: SigType.headline.copyWith(
                                  color: ink.text,
                                  fontSize: 24,
                                ),
                              ),
                            ),
                          ),
                          ExcludeSemantics(
                            child: Text(
                              '$coins coins · added at once',
                              style: SigType.label.copyWith(
                                color: ink.textMuted,
                              ),
                            ),
                          ),
                          ExcludeSemantics(
                            child: Text(
                              'ENDS IN $ends',
                              style: SigType.label.copyWith(
                                color: ink.textMuted,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Semantics(
                            container: true,
                            button: true,
                            enabled: enabled,
                            label: 'Buy ${deal.title} for $price',
                            excludeSemantics: true,
                            child: SigButton(
                              palette: ink,
                              label: price,
                              height: 44,
                              colour: ink.success,
                              onPressed: enabled ? onTap : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.palette, required this.text});

  final SignaturePalette palette;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(
      color: palette.warning,
      borderRadius: BorderRadius.circular(SigRadii.chip),
    ),
    child: Text(
      text,
      style: SigType.label.copyWith(color: palette.onAccent, fontSize: 10),
    ),
  );
}
