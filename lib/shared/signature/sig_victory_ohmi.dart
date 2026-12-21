import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';
import 'package:snap_circuit/shared/signature/sig_victory_moment.dart';
import 'package:snap_circuit/shared/signature/sig_victory_style.dart';

/// Ohmi behind the panel: cheering, hopping more for harder levels, with
/// a halo of the prestige colour for hard and super hard wins.
class SigVictoryOhmi extends StatelessWidget {
  const SigVictoryOhmi({
    required this.prestige,
    this.variant,
    required this.time,
    required this.still,
    required this.arrive,
    super.key,
  });

  final LevelPrestige prestige;

  /// A headline achievement: its colour for the halo, its emote, and at
  /// least the Hard hop (still within [travel]).
  final VictoryVariant? variant;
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
        : math.max(prestige.hop, variant == null ? 0 : 0.06) *
              h *
              math.sin(time * math.pi * 1.4).abs() *
              arrive;
    final halo = prestige != LevelPrestige.normal || variant != null;
    final glow = variant?.accent ?? prestige.tone.bright;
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
                    glow.withValues(alpha: 0.45 * arrive),
                    glow.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          SigMascot(
            height: h,
            pose: MascotPose.cheer,
            emote: variant?.emote ?? prestige.emote,
            still: still,
          ),
        ],
      ),
    );
  }
}
