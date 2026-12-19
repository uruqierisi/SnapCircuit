import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';

/// One way to continue the same attempt from Out of Moves (GDD §8):
/// undo, a booster, or more moves. [onPressed] null = shown, unavailable.
/// [art] is the option's illustration, [badge] what the player holds
/// ("×2", "FREE"), [coins] its coin price (shown with the coin icon).
final class SigRecovery {
  const SigRecovery({
    required this.label,
    required this.onPressed,
    this.art,
    this.badge,
    this.coins,
  });

  final String label;
  final VoidCallback? onPressed;
  final String? art;
  final String? badge;
  final int? coins;

  String get spoken => [
    label,
    ?badge,
    if (coins case final c?) '$c coins',
    if (onPressed == null) 'unavailable',
  ].join(', ');
}

/// An Out of Moves option as an illustrated tile (Phase 18B): the
/// booster's own art with the count the player holds, or the coin price.
class SigRecoveryTile extends StatelessWidget {
  const SigRecoveryTile({
    required this.palette,
    required this.option,
    super.key,
  });

  final SignaturePalette palette;
  final SigRecovery option;

  static const double height = 64;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final o = option;
    final enabled = o.onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: o.spoken,
      excludeSemantics: true,
      child: SigPressable(
        onTap: o.onPressed,
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: p.surfaceHigh,
              borderRadius: BorderRadius.circular(SigRadii.button),
              border: Border.all(color: p.surfaceEdge, width: 2),
            ),
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 5),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Column(
                  children: [
                    Expanded(child: _art(p, o)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        o.label,
                        maxLines: 1,
                        style: SigType.label.copyWith(
                          color: p.text,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                if (o.badge case final badge?)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: _Badge(palette: p, text: badge),
                  )
                else if (o.coins case final coins? when o.art != null)
                  // A booster paid in coins: its price on the art's corner.
                  Positioned(
                    right: -2,
                    top: -2,
                    child: _Badge(palette: p, text: '$coins', coin: true),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _art(SignaturePalette p, SigRecovery o) {
    final coins = o.coins;
    final art = o.art;
    if (art != null) {
      return Image(
        image: ResizeImage(AssetImage(art), width: 128),
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
      );
    }
    if (coins == null) return const SizedBox.shrink();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SigArt(size: 20, draw: (c) => SigIcons.coin(c, p)),
        const SizedBox(width: 3),
        Text(
          '$coins',
          style: SigType.counter.copyWith(color: p.text, fontSize: 18),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.palette, required this.text, this.coin = false});

  final SignaturePalette palette;
  final String text;
  final bool coin;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
    decoration: BoxDecoration(
      color: palette.accent,
      borderRadius: BorderRadius.circular(SigRadii.chip),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (coin) ...[
          SigArt(size: 11, draw: (c) => SigIcons.coin(c, palette)),
          const SizedBox(width: 2),
        ],
        Text(
          text,
          style: SigType.label.copyWith(color: palette.onAccent, fontSize: 10),
        ),
      ],
    ),
  );
}
