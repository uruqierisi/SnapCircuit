import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/events/sig_event_icons.dart';
import 'package:snap_circuit/game/events/energy_crate.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';

/// The Energy Crate opening (Phase 17.4) as one timeline [k] 0…1: the
/// crate charges and rattles, the lid bursts open in a ring of rays and
/// sparks, then settles glowing. [k] = 1 is the resting opened crate,
/// which is also what reduced motion shows.
class SigCrateOpening extends StatelessWidget {
  const SigCrateOpening({
    required this.palette,
    required this.tier,
    required this.k,
    required this.opened,
    this.size = 120,
    super.key,
  });

  final SignaturePalette palette;
  final CrateTier tier;
  final double k;
  final bool opened;
  final double size;

  /// Where the timeline bursts the lid.
  static const double burst = 0.38;

  /// Progress 0…1 of the content row [i] of [n] rising after the burst.
  static double row(double k, int i, int n) {
    final start = 0.55 + 0.2 * (n <= 1 ? 0 : i / (n - 1));
    return ((k - start) / 0.25).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final colour = SigEventIcons.tierColour(tier, p);
    final charging = opened && k < burst;
    final burstK = ((k - burst) / (1 - burst)).clamp(0.0, 1.0);
    final rattle = charging ? math.sin(k * 90) * 0.06 * (k / burst) : 0.0;
    final pop = opened && k >= burst
        ? 1 +
              0.18 *
                  math.sin(math.pi * burstK.clamp(0.0, 0.5) * 2) *
                  (1 - burstK)
        : 1.0 + (charging ? 0.06 * k / burst : 0.0);
    return SizedBox.square(
      dimension: size * 1.5,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (opened && k >= burst && k < 1)
            Positioned.fill(
              child: CustomPaint(painter: _Burst(p, colour, burstK)),
            ),
          Transform.rotate(
            angle: rattle,
            child: Transform.scale(
              scale: pop,
              child: SigArt(
                size: size,
                draw: (c) => SigEventIcons.crate(
                  c,
                  p,
                  tier,
                  opened: opened && k >= burst,
                  ready: !opened || charging,
                ),
              ),
            ),
          ),
          // Ohmi points at the crate, then cheers when it bursts.
          Positioned(
            left: -size * 0.18,
            bottom: 0,
            height: size * 0.55,
            child: ExcludeSemantics(
              child: SigMascot(
                height: size * 0.55,
                still: true,
                pose: opened && k >= burst
                    ? MascotPose.cheer
                    : MascotPose.point,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Burst extends CustomPainter {
  _Burst(this.p, this.colour, this.k);

  final SignaturePalette p;
  final Color colour;
  final double k;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset(0, -size.height * 0.06));
    final r = size.shortestSide / 2;
    final fade = 1 - k;
    // Shock ring.
    canvas.drawCircle(
      c,
      r * (0.3 + 0.7 * Curves.easeOutCubic.transform(k)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.06 * fade
        ..color = p.core.withValues(alpha: 0.8 * fade),
    );
    // Rays.
    final ray = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * 0.035
      ..color = colour.withValues(alpha: 0.9 * fade);
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6 + 0.13;
      final d = Offset(math.cos(a), math.sin(a));
      final r0 = r * (0.25 + 0.45 * k);
      final r1 = r0 + r * (i.isEven ? 0.3 : 0.18) * fade;
      canvas.drawLine(c + d * r0, c + d * r1, ray);
    }
    // Sparks thrown out and falling.
    final spark = Paint()..color = p.core.withValues(alpha: fade);
    for (var i = 0; i < 14; i++) {
      final a = -math.pi / 2 + (i - 6.5) * 0.24;
      final speed = r * (0.7 + 0.25 * ((i * 37) % 5) / 5);
      final at =
          c +
          Offset(math.cos(a), math.sin(a)) * speed * k +
          Offset(0, r * 0.9 * k * k);
      canvas.drawCircle(at, r * 0.025 * (1 + fade), spark);
    }
  }

  @override
  bool shouldRepaint(_Burst old) => old.k != k;
}
