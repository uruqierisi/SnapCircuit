import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// A round Home entry point over the lab art, with an optional dot that
/// marks something waiting (daily reward, challenge, events).
class SigRailButton extends StatelessWidget {
  const SigRailButton({
    super.key,
    required this.palette,
    required this.label,
    required this.semantics,
    required this.dot,
    required this.draw,
    required this.onTap,
  });

  final SignaturePalette palette;
  final String label;
  final String semantics;
  final bool dot;
  final void Function(Canvas) draw;
  final VoidCallback onTap;

  static const double size = 56;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Semantics(
      button: true,
      label: semantics,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: size,
                  height: size,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: p.accent, width: 2.5),
                    boxShadow: [
                      BoxShadow(
                        color: p.shadow,
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: SigArt(size: size, draw: draw),
                ),
                if (dot)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: p.danger,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.surface, width: 2.5),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            _RailLabel(palette: p, text: label),
          ],
        ),
      ),
    );
  }
}

class _RailLabel extends StatelessWidget {
  const _RailLabel({required this.palette, required this.text});

  final SignaturePalette palette;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(
      color: palette.surface.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(SigRadii.chip),
    ),
    child: Text(
      text,
      style: SigType.label.copyWith(color: palette.text, fontSize: 10),
    ),
  );
}
