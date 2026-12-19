import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/events/crate_layers.dart';
import 'package:snap_circuit/features/events/sig_crate_cinematic.dart';
import 'package:snap_circuit/features/events/sig_crate_layered.dart';
import 'package:snap_circuit/game/events/energy_crate.dart';

/// The crate's own motion through the opening (Phase 18B, layered art):
/// it falls in and lands with a squash that springs back, rattles while
/// it charges, jolts as the latches release, and the lid lifts off.
abstract final class CrateMotion {
  /// The crate at time [t] (seconds); [k] 0…1 is the charge → open
  /// span, [lead] the time the reveal starts.
  static Widget build({
    required CrateTier tier,
    required double width,
    required Color colour,
    required double t,
    required double entrance,
    required double k,
    required double lead,
    required double clock,
  }) {
    final l = CrateLayers.of(tier);
    final charge = (k / SigCrateCinematic.unlockAt).clamp(0.0, 1.0);
    final unlock =
        ((k - SigCrateCinematic.unlockAt) /
                (SigCrateCinematic.openAt - SigCrateCinematic.unlockAt))
            .clamp(0.0, 1.0);
    final open =
        ((k - SigCrateCinematic.openAt) / (1 - SigCrateCinematic.openAt)).clamp(
          0.0,
          1.0,
        );
    final fall = (t / entrance).clamp(0.0, 1.0);
    final drop = (1 - Curves.easeInCubic.transform(fall)) * 420;
    final sinceLand = t - entrance;
    final squash = sinceLand < 0
        ? 0.0
        : math.exp(-sinceLand * 9) * math.cos(sinceLand * 26);
    final shake = charge > 0 && open == 0
        ? math.sin(clock * 70) * 0.035 * charge * (1 - unlock)
        : 0.0;
    final jolt = unlock > 0 && unlock < 1 ? math.sin(unlock * math.pi) : 0.0;
    return Transform.translate(
      offset: Offset(0, -drop),
      child: SigCrateLayered(
        layers: l,
        width: width,
        colour: colour,
        hot: SignaturePalette.darkMode.core,
        seam: math.max(charge * charge, jolt),
        arcs: open > 0 ? 0 : charge,
        open: open == 0 ? jolt * 0.04 : open,
        light: t >= lead ? 1 : open,
        squash: squash,
        rattle: shake,
        time: clock,
      ),
    );
  }
}
