import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';
import 'package:snap_circuit/shared/signature/sig_victory_moment.dart';
import 'package:snap_circuit/shared/signature/sig_victory_style.dart';

/// The victory's Ohmi: cheering, hopping more for harder levels, with a
/// halo of the prestige (or headline) colour. Full body, or a framed
/// [portrait] badge where the screen has no room for the whole figure
/// (placed by `VictoryOhmiPlacement`, Phase 18F.1 §10.1).
class SigVictoryOhmi extends StatelessWidget {
  const SigVictoryOhmi({
    required this.prestige,
    this.variant,
    required this.time,
    required this.still,
    required this.arrive,
    this.height = SigVictory.mascotHeight,
    this.portrait = false,
    super.key,
  });

  final LevelPrestige prestige;

  /// A headline achievement: its colour for the halo, its emote, and at
  /// least the Hard hop (still within [travel]).
  final VictoryVariant? variant;
  final double time;

  /// Largest upward travel of Ohmi's box (the super hard hop plus the
  /// idle hover), as a fraction of its height. The placement keeps Ohmi
  /// this far below the stars' top, so at the top of its hop it still
  /// never rises over the board (Phase 18B).
  static const double travel = 0.08 + 0.012;

  /// How much larger than the badge the figure inside a portrait is
  /// drawn, so the badge frames the head and shoulders.
  static const double portraitZoom = 1.55;
  final bool still;
  final double arrive;

  /// Box height (full body) or badge diameter (portrait).
  final double height;
  final bool portrait;

  double get _hop => still
      ? 0.0
      : math.max(prestige.hop, variant == null ? 0 : 0.06) *
            height *
            math.sin(time * math.pi * 1.4).abs() *
            arrive;

  @override
  Widget build(BuildContext context) {
    final glow = variant?.accent ?? prestige.tone.bright;
    final mascot = SigMascot(
      height: portrait ? height * portraitZoom : height,
      pose: MascotPose.cheer,
      emote: variant?.emote ?? prestige.emote,
      still: still,
    );
    if (portrait) return _portrait(glow, mascot);
    final halo = prestige != LevelPrestige.normal || variant != null;
    return Transform.translate(
      offset: Offset(0, -_hop),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (halo)
            Container(
              width: height * 0.9,
              height: height * 0.9,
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
          mascot,
        ],
      ),
    );
  }

  /// A round badge on the panel rim: Ohmi bobs inside a ring of the
  /// victory colour, cut by the frame on purpose (never by the panel).
  Widget _portrait(Color glow, Widget mascot) => Container(
    width: height,
    height: height,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [glow.withValues(alpha: 0.55), prestige.tone.deep],
      ),
      border: Border.all(color: glow, width: 2),
    ),
    child: ClipOval(
      child: OverflowBox(
        maxWidth: height * portraitZoom,
        maxHeight: height * portraitZoom,
        alignment: Alignment.topCenter,
        child: Transform.translate(
          offset: Offset(0, height * 0.06 - _hop * 0.5),
          child: mascot,
        ),
      ),
    ),
  );
}
