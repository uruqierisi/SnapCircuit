import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// A product on display in Ohmi's Power Workshop (Phase 18C): its own
/// illustration on a lit pedestal, a quantity badge, the name, its state
/// (owned, locked, full), and the price on the buy button. Unaffordable
/// products stay tappable so the panel can say how many coins are
/// missing; only locked and full products are dead ends.
class SigProductCard extends StatelessWidget {
  const SigProductCard({
    required this.palette,
    required this.art,
    required this.title,
    required this.detail,
    required this.price,
    required this.enabled,
    required this.onTap,
    required this.buyLabel,
    this.badge,
    this.action,
    this.coinPrice = true,
    this.artSize = 76,
    this.highlight = false,
    this.spokenTitle,
    super.key,
  });

  /// What a screen reader calls the product, if not [title] ("2 × Hammer").
  final String? spokenTitle;

  final SignaturePalette palette;
  final Widget art;
  final String title;
  final String detail;

  /// The price shown on the button (coins, or a store's price text).
  final String price;
  final bool enabled;
  final VoidCallback onTap;

  /// What a screen reader hears for the button.
  final String buyLabel;

  /// A quantity badge over the art ("×3").
  final String? badge;

  /// Replaces the price on the button (LOCKED, FULL, OWNED).
  final String? action;

  /// Shows the coin icon on the price.
  final bool coinPrice;
  final double artSize;

  /// A gold edge for the best value or featured product.
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final dimmed = action != null;
    return Semantics(
      container: true,
      label: '${spokenTitle ?? title}. $detail',
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [p.surfaceHigh, p.surface],
          ),
          borderRadius: BorderRadius.circular(SigRadii.panel),
          border: Border.all(
            color: highlight ? p.gold : p.surfaceEdge,
            width: highlight ? 2 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: p.shadow,
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: SizedBox(
                height: artSize,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      bottom: 0,
                      child: _Pedestal(palette: p, width: artSize * 1.2),
                    ),
                    Opacity(opacity: dimmed ? 0.55 : 1, child: art),
                    if (badge case final b?)
                      Positioned(
                        top: -2,
                        left: 0,
                        child: _Badge(palette: p, text: b),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            ExcludeSemantics(
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      title,
                      maxLines: 1,
                      style: SigType.body.copyWith(
                        color: p.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    detail,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: SigType.label.copyWith(
                      color: p.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Semantics(
              container: true,
              button: true,
              enabled: enabled,
              label: action == null
                  ? buyLabel
                  : '${spokenTitle ?? title} $action',
              excludeSemantics: true,
              child: SigButton(
                palette: p,
                label: action ?? price,
                height: 42,
                icon: action == null && coinPrice
                    ? SigArt(size: 18, draw: (c) => SigIcons.coin(c, p))
                    : null,
                onPressed: enabled ? onTap : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pedestal extends StatelessWidget {
  const _Pedestal({required this.palette, required this.width});

  final SignaturePalette palette;
  final double width;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: width * 0.2,
    decoration: BoxDecoration(
      shape: BoxShape.rectangle,
      borderRadius: BorderRadius.all(Radius.elliptical(width / 2, width * 0.1)),
      gradient: RadialGradient(
        colors: [
          palette.energyOf(0).withValues(alpha: 0.45),
          palette.energyOf(0).withValues(alpha: 0),
        ],
      ),
    ),
  );
}

class _Badge extends StatelessWidget {
  const _Badge({required this.palette, required this.text});

  final SignaturePalette palette;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: palette.gold,
      borderRadius: BorderRadius.circular(SigRadii.chip),
    ),
    child: Text(
      text,
      // Dark ink on gold in both themes (AA on the gold chip).
      style: SigType.label.copyWith(
        color: SignaturePalette.light.text,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
