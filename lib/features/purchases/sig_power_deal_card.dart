import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/purchases/sig_store_offers.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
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
    return Semantics(
      container: true,
      label:
          'Power deal${testStore ? ', test store' : ''}. ${deal.title}: '
          '$coins coins. Offer ends in $ends.',
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 14),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(SigRadii.panel),
          border: Border.all(color: p.gold, width: 2),
          boxShadow: [
            BoxShadow(
              color: p.shadow,
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: Row(
                children: [
                  Text(
                    'POWER DEAL',
                    style: SigType.label.copyWith(color: p.text),
                  ),
                  if (testStore) ...[
                    const SizedBox(width: 8),
                    _Tag(palette: p, text: 'TEST STORE'),
                  ],
                  const Spacer(),
                  Text(
                    'ENDS IN $ends',
                    style: SigType.label.copyWith(color: p.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                ExcludeSemantics(
                  child: SigArt(size: 56, draw: (c) => SigIcons.coin(c, p)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          deal.title.toUpperCase(),
                          style: SigType.headline.copyWith(
                            color: p.text,
                            fontSize: 22,
                          ),
                        ),
                        Text(
                          '$coins coins · added at once',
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
                    enabled: enabled,
                    label: 'Buy ${deal.title} for $price',
                    excludeSemantics: true,
                    child: SigButton(
                      palette: p,
                      label: price,
                      height: 46,
                      onPressed: enabled ? onTap : null,
                    ),
                  ),
                ),
              ],
            ),
          ],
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
