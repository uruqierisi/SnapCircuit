import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';
import 'package:snap_circuit/shared/signature/sig_victory_style.dart';

/// Ohmi behind the panel: cheering, hopping more for harder levels, with
/// a halo of the prestige colour for hard and super hard wins.
class SigVictoryOhmi extends StatelessWidget {
  const SigVictoryOhmi({
    required this.prestige,
    required this.time,
    required this.still,
    required this.arrive,
    super.key,
  });

  final LevelPrestige prestige;
  final double time;

  /// Largest upward travel of Ohmi's box (the super hard hop plus the
  /// idle hover), as a fraction of its height. The victory panel places
  /// Ohmi this far below the stars' top, so at the top of its hop it
  /// still never rises over the board (Phase 18B).
  static const double travel = 0.08 + 0.012;
  final bool still;
  final double arrive;

  @override
  Widget build(BuildContext context) {
    const h = SigVictory.mascotHeight;
    final hop = still
        ? 0.0
        : prestige.hop * h * math.sin(time * math.pi * 1.4).abs() * arrive;
    final halo = prestige != LevelPrestige.normal;
    return Transform.translate(
      offset: Offset(0, -hop),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (halo)
            Container(
              width: h * 0.9,
              height: h * 0.9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    prestige.tone.bright.withValues(alpha: 0.45 * arrive),
                    prestige.tone.bright.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          SigMascot(
            height: h,
            pose: MascotPose.cheer,
            emote: prestige.emote,
            still: still,
          ),
        ],
      ),
    );
  }
}
