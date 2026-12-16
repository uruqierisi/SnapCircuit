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
    super.key,
  });

  final SignaturePalette palette;
  final int lives;
  final int maxLives;
  final double crack;
  final double size;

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
    if (!spent) return art;
    // Cracked: a short shake, then the halves sink and fade.
    final shake = math.sin(crack * math.pi * 6) * (1 - crack) * 2.5;
    return Opacity(
      opacity: (1.4 - crack).clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(shake, crack * size * 0.35),
        child: art,
      ),
    );
  }
}
