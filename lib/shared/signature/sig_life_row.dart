import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// The player's lives as a row of hearts (Phase 18.11): [lives] full,
/// the rest empty. While [crack] runs (0…1, only after the life has been
/// deducted and saved) the last full heart cracks, sinks and fades.
class SigLifeRow extends StatelessWidget {
  const SigLifeRow({
    required this.palette,
    required this.lives,
    required this.maxLives,
    this.crack = 0,
    this.size = 20,
    this.still = false,
    super.key,
  });

  final SignaturePalette palette;
  final int lives;
  final int maxLives;
  final double crack;
  final double size;

  /// Reduced motion: no shake or bounce; the spent heart only fades.
  final bool still;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final shown = math.max(maxLives, lives);
    return Semantics(
      label: crack > 0
          ? 'A life was used, ${lives - 1} of $maxLives left'
          : '$lives of $maxLives lives',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < shown; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: _heart(p, i),
            ),
        ],
      ),
    );
  }

  Widget _heart(SignaturePalette p, int i) {
    final spent = crack > 0 && i == lives - 1;
    final art = SigArt(
      size: size,
      draw: (c) => i >= lives
          ? SigIcons.heart(c, p, empty: true)
          : SigIcons.heart(c, p, crack: spent ? crack : 0),
    );
    // The hearts that remain settle with one small bounce once the spent
    // heart has broken (Phase 18F §17).
    if (!spent) {
      if (crack <= 0 || i >= lives || still) return art;
      final k = SigIcons.heartBreak(crack);
      final settle =
          1 + 0.06 * math.sin(math.pi * ((k - 0.4) / 0.5).clamp(0, 1));
      return Transform.scale(scale: settle, child: art);
    }
    // Broken: a short shake, then the halves sink and fade.
    final k = SigIcons.heartBreak(crack);
    if (still) {
      return Opacity(opacity: (1.4 - k).clamp(0.0, 1.0), child: art);
    }
    final shake = math.sin(k * math.pi * 6) * (1 - k) * 2.5;
    return Opacity(
      opacity: (1.4 - k).clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(shake, k * size * 0.35),
        child: art,
      ),
    );
  }
}
