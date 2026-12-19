import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/features/store/delivery_units.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// An inventory counter on the delivery: "HINT  0 → 2", the number
/// ticking up as each item lands (Phase 18C Part 2). Screen readers hear
/// the final count.
class DeliveryCounter extends StatelessWidget {
  const DeliveryCounter({required this.count, required this.shown, super.key});

  final DeliveryCount count;

  /// The number on the counter now.
  final int shown;

  @override
  Widget build(BuildContext context) {
    const p = SignaturePalette.darkMode;
    final c = count;
    final full = shown >= c.to;
    return Semantics(
      container: true,
      label: '${c.label} now ${c.to}',
      excludeSemantics: true,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.xs,
        ),
        decoration: BoxDecoration(
          color: p.surface.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(SigRadii.chip),
          border: Border.all(color: full ? p.gold : p.surfaceEdge, width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(c.label, style: SigType.label.copyWith(color: p.textMuted)),
            const SizedBox(width: Space.md),
            Text(
              '${c.from}',
              style: SigType.counter.copyWith(color: p.textMuted, fontSize: 16),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              // Drawn, so it never depends on the icon font (Part 2 §6).
              child: SigArt(
                size: 14,
                draw: (canvas) => canvas.drawPath(
                  SigIcons.arrowRight(),
                  Paint()..color = p.gold,
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: SigMotion.press * 2,
              transitionBuilder: (child, a) => ScaleTransition(
                scale: Tween(begin: 1.5, end: 1.0).animate(a),
                child: FadeTransition(opacity: a, child: child),
              ),
              child: Text(
                '$shown',
                key: ValueKey(shown),
                style: SigType.counter.copyWith(
                  color: full ? p.gold : p.text,
                  fontSize: 22,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
