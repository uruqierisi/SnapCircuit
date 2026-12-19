import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/features/events/crate_layers.dart';

/// A layered Energy Crate (Phase 18B), pure presentation. The base stays
/// whole; only the lid moves. [seam] 0…1 lights the joint while it
/// charges, [arcs] 0…1 throws electric arcs round it, [open] 0…1 lifts
/// and tips the lid away, [light] 0…1 is the energy rising from inside,
/// [squash] is a landing squash (−1…1), [rattle] a small shake angle.
class SigCrateLayered extends StatelessWidget {
  const SigCrateLayered({
    required this.layers,
    required this.width,
    required this.colour,
    required this.hot,
    this.seam = 0,
    this.arcs = 0,
    this.open = 0,
    this.light = 0,
    this.squash = 0,
    this.rattle = 0,
    this.time = 0,
    super.key,
  });

  final CrateLayers layers;
  final double width;
  final Color colour;

  /// The white-hot core of the arcs.
  final Color hot;
  final double seam;
  final double arcs;
  final double open;
  final double light;
  final double squash;
  final double rattle;
  final double time;

  /// Room above the closed crate for the lid's flight and the light.
  static const double headroom = 0.9;

  /// Box height for [width].
  static double heightFor(CrateLayers l, double width) =>
      width * (l.closedHeight + headroom);

  @override
  Widget build(BuildContext context) {
    final l = layers;
    final w = width;
    final baseTop = w * (headroom + (l.lidTop < 0 ? -l.lidTop : 0));
    final lidW = w * l.lidWidth;
    final lidH = w * l.lidHeight;
    final lift = Curves.easeOutCubic.transform(open);
    final lidY = baseTop + w * l.lidTop - lift * w * 0.85;
    final mouth = Offset(w / 2, baseTop + w * l.mouth);
    return SizedBox(
      width: w,
      height: heightFor(l, w),
      child: Transform.rotate(
        angle: rattle,
        alignment: Alignment.bottomCenter,
        child: Transform(
          alignment: Alignment.bottomCenter,
          transform: Matrix4.diagonal3Values(
            1 + 0.08 * squash,
            1 - 0.1 * squash,
            1,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Energy beam rising from the mouth, behind the lid.
              Positioned.fill(
                child: CustomPaint(
                  painter: _Beam(colour, mouth, w, light, time),
                ),
              ),
              Positioned(
                left: 0,
                top: baseTop,
                width: w,
                height: w * l.baseAspect,
                child: Image(image: l.base, gaplessPlayback: true),
              ),
              // Light pooled inside the open crate, over the base.
              Positioned.fill(
                child: CustomPaint(
                  painter: _Glow(colour, mouth, w, light, seam, l, baseTop),
                ),
              ),
              Positioned(
                left: (w - lidW) / 2,
                top: lidY,
                width: lidW,
                height: lidH,
                child: Opacity(
                  opacity: (1 - (open - 0.55) / 0.45).clamp(0.0, 1.0),
                  child: Transform.rotate(
                    angle: -0.42 * lift,
                    child: Image(image: l.lid, gaplessPlayback: true),
                  ),
                ),
              ),
              if (arcs > 0)
                Positioned.fill(
                  child: CustomPaint(
                    painter: _Arcs(colour, hot, w, baseTop, l, arcs, time),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Beam extends CustomPainter {
  _Beam(this.colour, this.mouth, this.w, this.k, this.time);

  final Color colour;
  final Offset mouth;
  final double w;
  final double k;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    if (k <= 0) return;
    final top = mouth.dy - w * 1.1;
    final rect = Rect.fromLTRB(
      mouth.dx - w * 0.36,
      top,
      mouth.dx + w * 0.36,
      mouth.dy,
    );
    final flicker = 0.9 + 0.1 * math.sin(time * 13);
    canvas.drawPath(
      Path()
        ..moveTo(mouth.dx - w * 0.3, mouth.dy)
        ..lineTo(mouth.dx - w * 0.42, top)
        ..lineTo(mouth.dx + w * 0.42, top)
        ..lineTo(mouth.dx + w * 0.3, mouth.dy)
        ..close(),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            colour.withValues(alpha: 0.75 * k * flicker),
            colour.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_Beam old) => old.k != k || old.time != time;
}

class _Glow extends CustomPainter {
  _Glow(
    this.colour,
    this.mouth,
    this.w,
    this.k,
    this.seam,
    this.l,
    this.baseTop,
  );

  final Color colour;
  final Offset mouth;
  final double w;
  final double k;
  final double seam;
  final CrateLayers l;
  final double baseTop;

  @override
  void paint(Canvas canvas, Size size) {
    if (k > 0) {
      final r = w * 0.42;
      canvas.drawOval(
        Rect.fromCenter(center: mouth, width: r * 2, height: r * 0.9),
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = RadialGradient(
            colors: [
              colour.withValues(alpha: 0.9 * k),
              colour.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: mouth, radius: r)),
      );
    }
    if (seam > 0) {
      // The joint between lid and base, lit from inside.
      final y = baseTop + w * (l.rim + l.seat);
      final rect = Rect.fromCenter(
        center: Offset(w / 2, y - w * 0.02),
        width: w * l.lidWidth * 1.02,
        height: w * 0.09,
      );
      canvas.drawOval(
        rect,
        Paint()
          ..blendMode = BlendMode.plus
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.02)
          ..color = colour.withValues(alpha: 0.85 * seam),
      );
    }
  }

  @override
  bool shouldRepaint(_Glow old) => old.k != k || old.seam != seam;
}

/// Short jagged arcs jumping round the crate while it charges.
class _Arcs extends CustomPainter {
  _Arcs(this.colour, this.hot, this.w, this.baseTop, this.l, this.k, this.time);

  final Color colour;
  final Color hot;
  final double w;
  final double baseTop;
  final CrateLayers l;
  final double k;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = (time * 14).floor();
    final rnd = math.Random(frame);
    final count = (1 + 4 * k).round();
    final centre = Offset(w / 2, baseTop + w * l.baseAspect * 0.45);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = w * 0.012
      ..color = colour.withValues(alpha: 0.9 * k);
    final core = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.005
      ..color = hot.withValues(alpha: 0.9 * k);
    for (var i = 0; i < count; i++) {
      final a = rnd.nextDouble() * 2 * math.pi;
      final r0 = w * (0.46 + 0.05 * rnd.nextDouble());
      var at = centre + Offset(math.cos(a) * r0, math.sin(a) * r0 * 0.9);
      final path = Path()..moveTo(at.dx, at.dy);
      for (var s = 0; s < 4; s++) {
        final out = Offset(math.cos(a), math.sin(a)) * w * 0.05;
        final jitter = Offset(
          (rnd.nextDouble() - 0.5) * w * 0.07,
          (rnd.nextDouble() - 0.5) * w * 0.07,
        );
        at += out + jitter;
        path.lineTo(at.dx, at.dy);
      }
      canvas
        ..drawPath(path, paint)
        ..drawPath(path, core);
    }
  }

  @override
  bool shouldRepaint(_Arcs old) => old.k != k || old.time != time;
}
