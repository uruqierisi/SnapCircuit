import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// Remove Ads as its own full-width card (Phase 18C Part 2): the ad-free
/// shield, what it does, its store price or OWNED, and Restore Purchases
/// right beneath it, where a player who bought it before looks first.
class SigRemoveAdsCard extends StatelessWidget {
  const SigRemoveAdsCard({
    required this.palette,
    required this.price,
    required this.owned,
    required this.enabled,
    required this.onBuy,
    required this.onRestore,
    super.key,
  });

  final SignaturePalette palette;
  final String price;
  final bool owned;
  final bool enabled;
  final VoidCallback onBuy;
  final VoidCallback onRestore;

  static const String title = 'Remove ads';

  String get detail => owned
      ? 'Owned · no automatic ads'
      : 'No automatic ads. Rewarded ads stay optional.';

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        Space.sm,
        Space.sm,
        Space.md,
        Space.sm,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [p.surfaceHigh, p.surface],
        ),
        borderRadius: BorderRadius.circular(SigRadii.panel),
        border: Border.all(color: p.surfaceEdge, width: 1.5),
        boxShadow: [
          BoxShadow(color: p.shadow, blurRadius: 6, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            label: '$title. $detail',
            child: Row(
              children: [
                ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: 76,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            p.energyOf(0).withValues(alpha: 0.35),
                            p.energyOf(0).withValues(alpha: 0),
                          ],
                        ),
                      ),
                      child: Opacity(
                        opacity: owned ? 0.6 : 1,
                        child: Image(
                          image: ResizeImage(
                            AssetImage(ArtAssets.store('remove_ads')),
                            width: 240,
                          ),
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title.toUpperCase(),
                          style: SigType.headline.copyWith(
                            color: p.text,
                            fontSize: 20,
                          ),
                        ),
                        Text(
                          detail,
                          maxLines: 2,
                          style: SigType.label.copyWith(
                            color: p.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: Space.sm),
                SizedBox(
                  width: 104,
                  child: Semantics(
                    container: true,
                    button: true,
                    enabled: enabled && !owned,
                    label: owned ? '$title OWNED' : 'Buy $title for $price',
                    excludeSemantics: true,
                    child: SigButton(
                      palette: p,
                      label: owned ? 'OWNED' : price,
                      height: 42,
                      onPressed: enabled && !owned ? onBuy : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(color: p.surfaceEdge, height: Space.md),
          SigButton.secondary(
            palette: p,
            label: 'RESTORE PURCHASES',
            height: 40,
            onPressed: enabled ? onRestore : null,
          ),
        ],
      ),
    );
  }
}
