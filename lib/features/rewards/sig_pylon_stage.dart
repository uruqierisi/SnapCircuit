import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';

/// The Journey pylon as the source of a Claim All (Phase 18C Part 2): it
/// stands on a lit platform, energy climbs it from base to top
/// ([charge] 0…1), it bursts as the rewards come out ([burst] 0…1), and
/// Ohmi beside it throws the switch, then celebrates.
class SigPylonStage extends StatelessWidget {
  const SigPylonStage({
    required this.art,
    required this.charge,
    required this.burst,
    required this.time,
    required this.height,
    this.still = false,
    super.key,
  });

  final String art;
  final double charge;
  final double burst;
  final double time;
  final double height;
  final bool still;

  @override
  Widget build(BuildContext context) {
    const p = SignaturePalette.darkMode;
    final h = height;
    final ohmi = h * 0.72;
    return SizedBox(
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _PylonPainter(
                charge: charge,
                burst: burst,
                time: time,
                colour: p.energyOf(0),
                rim: p.gold,
                floor: p.surfaceHigh,
              ),
            ),
          ),
          Positioned(
            bottom: h * 0.09,
            height: h * 0.86,
            child: Image(
              image: ResizeImage(AssetImage(art), width: 384),
              filterQuality: FilterQuality.medium,
            ),
          ),
          // Energy rising inside the pylon, drawn over it.
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _ChargePainter(
                  charge: charge,
                  burst: burst,
                  colour: p.energyOf(0),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            bottom: 0,
            child: SigOhmiActor(
              act: burst <= 0
                  ? (charge > 0 ? OhmiAct.operate : OhmiAct.watch)
                  : OhmiAct.celebrate,
              height: ohmi,
              time: time,
              look: const Offset(0.9, -0.4),
              still: still,
            ),
          ),
        ],
      ),
    );
  }
}

/// The platform disc under the pylon and the burst ring.
class _PylonPainter extends CustomPainter {
  _PylonPainter({
    required this.charge,
    required this.burst,
    required this.time,
    required this.colour,
    required this.rim,
    required this.floor,
  });

  final double charge;
  final double burst;
  final double time;
  final Color colour;
  final Color rim;
  final Color floor;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.92);
    final w = size.height * 0.95;
    final disc = Rect.fromCenter(center: c, width: w, height: w * 0.22);
    canvas
      ..drawOval(
        disc.inflate(w * 0.12),
        Paint()
          ..shader = RadialGradient(
            colors: [
              colour.withValues(alpha: 0.15 + 0.35 * charge),
              colour.withValues(alpha: 0),
            ],
          ).createShader(disc.inflate(w * 0.12)),
      )
      ..drawOval(
        disc,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [floor, Color.lerp(floor, rim, 0.25) ?? floor],
          ).createShader(disc),
      )
      ..drawOval(
        disc,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = rim,
      )
      ..drawOval(
        disc.deflate(w * 0.06),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = colour.withValues(
            alpha: 0.3 + 0.6 * charge * (0.85 + 0.15 * math.sin(time * 6)),
          ),
      );
    if (burst > 0 && burst < 1) {
      final top = Offset(size.width / 2, size.height * 0.2);
      final r = size.height * (0.15 + 0.9 * burst);
      canvas.drawCircle(
        top,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6 * (1 - burst)
          ..color = colour.withValues(alpha: 0.8 * (1 - burst)),
      );
      final rays = Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3
        ..color = rim.withValues(alpha: 0.9 * (1 - burst));
      for (var i = 0; i < 10; i++) {
        final a = i * math.pi / 5 + 0.3;
        final d = Offset(math.cos(a), math.sin(a));
        canvas.drawLine(top + d * r * 0.55, top + d * r * 0.8, rays);
      }
    }
  }

  @override
  bool shouldRepaint(_PylonPainter old) =>
      old.charge != charge || old.burst != burst || old.time != time;
}

/// A band of light climbing the pylon's column, then a flash at the top.
class _ChargePainter extends CustomPainter {
  _ChargePainter({
    required this.charge,
    required this.burst,
    required this.colour,
  });

  final double charge;
  final double burst;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    if (charge <= 0) return;
    final h = size.height;
    final base = h * 0.88;
    final top = h * 0.14;
    final level = base - (base - top) * charge;
    final column = Rect.fromLTRB(
      size.width / 2 - h * 0.07,
      level,
      size.width / 2 + h * 0.07,
      base,
    );
    final fade = burst > 0 ? 1 - burst : 1.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(column, Radius.circular(h * 0.07)),
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            colour.withValues(alpha: 0.85 * fade),
            colour.withValues(alpha: 0.25 * fade),
          ],
        ).createShader(column)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    if (burst > 0 && burst < 1) {
      canvas.drawCircle(
        Offset(size.width / 2, top),
        h * 0.18 * (0.5 + burst),
        Paint()
          ..color = colour.withValues(alpha: 0.7 * (1 - burst))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
    }
  }

  @override
  bool shouldRepaint(_ChargePainter old) =>
      old.charge != charge || old.burst != burst;
}
