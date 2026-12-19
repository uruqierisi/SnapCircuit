import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/features/rewards/scene_frame.dart';

/// The charging bay reacting to the crate (Phase 18C): the crate's
/// contact shadow and a pool of its light on the platform, the
/// platform's seven rim lights switching on one by one as it charges,
/// energy pulses running in along the floor cables, and the burst of
/// light when the lid comes off.
class CrateBayPainter extends CustomPainter {
  CrateBayPainter({
    required this.frame,
    required this.colour,
    required this.crateWidth,
    required this.landed,
    required this.charge,
    required this.unlock,
    required this.open,
    required this.burst,
    required this.power,
    required this.time,
  });

  final SceneFrame frame;
  final Color colour;
  final double crateWidth;

  /// 0 while falling, 1 once on the platform (the shadow tightens).
  final double landed;
  final double charge;
  final double unlock;
  final double open;

  /// 0…1 the lid burst; [power] scales it by tier (spark < surge).
  final double burst;
  final double power;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final top = frame.point(SceneFixtures.bayPlatform);
    _shadow(canvas, top);
    _cables(canvas, size);
    _lights(canvas);
    if (burst > 0 && burst < 1) _burst(canvas, top);
  }

  void _shadow(Canvas canvas, Offset top) {
    final w = crateWidth * (1.3 - 0.25 * landed);
    canvas.drawOval(
      Rect.fromCenter(
        center: top + Offset(0, w * 0.02),
        width: w,
        height: w * 0.22,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.55 * landed)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.05),
    );
    final glow = math.max(charge * 0.6, open);
    if (glow <= 0) return;
    final pool = frame.w(SceneFixtures.bayPlatformWidth);
    canvas.drawOval(
      Rect.fromCenter(center: top, width: pool, height: pool * 0.26),
      Paint()
        ..color = colour.withValues(alpha: 0.3 * glow)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, pool * 0.06),
    );
  }

  void _cables(Canvas canvas, Size size) {
    if (charge <= 0 || open >= 1) return;
    final y = frame.at(0, 0.655).dy;
    final r = frame.w(0.011);
    final glow = Paint()
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 1.5);
    // Each cable runs from the screen edge in to the platform's side.
    final runs = [
      (from: math.max(0.0, frame.image.left), to: frame.at(0.2, 0).dx),
      (from: math.min(size.width, frame.image.right), to: frame.at(0.8, 0).dx),
    ];
    for (final run in runs) {
      for (var i = 0; i < 4; i++) {
        final k = (time * (0.9 + 1.6 * charge) + i / 4) % 1;
        final x = run.from + (run.to - run.from) * k;
        final a = charge * math.sin(k * math.pi);
        canvas.drawCircle(
          Offset(x, y),
          r,
          glow..color = colour.withValues(alpha: a),
        );
      }
    }
  }

  void _lights(Canvas canvas) {
    const lights = SceneFixtures.bayLights;
    final r = frame.w(0.009);
    final on = charge * lights.length;
    final glow = Paint()
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 2.2);
    for (var i = 0; i < lights.length; i++) {
      // Lit from the outside in, as the cables feed the platform.
      final order = (i - (lights.length - 1) / 2).abs();
      final rank = (lights.length - 1) / 2 - order;
      final level = math.max(
        ((on / 2) - rank).clamp(0.0, 1.0) * 0.8,
        math.max(unlock * (0.6 + 0.4 * math.sin(time * 30)).abs(), open * 0.9),
      );
      if (level <= 0) continue;
      final p = frame.point(lights[i]);
      canvas
        ..drawCircle(
          p,
          r * 2.4,
          glow..color = colour.withValues(alpha: level * 0.8),
        )
        ..drawCircle(
          p,
          r,
          Paint()..color = Color.lerp(colour, Colors.white, 0.6 * level)!,
        );
    }
  }

  void _burst(Canvas canvas, Offset top) {
    final mouth = top - Offset(0, crateWidth * 0.75);
    final e = Curves.easeOutCubic.transform(burst);
    final r = crateWidth * (0.6 + 1.6 * e) * (0.7 + 0.3 * power);
    canvas.drawCircle(
      mouth,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.7 * (1 - burst) * power),
            colour.withValues(alpha: 0.45 * (1 - burst) * power),
            colour.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: mouth, radius: r)),
    );
    final rings = power > 0.9 ? 2 : 1;
    for (var i = 0; i < rings; i++) {
      final k = (burst - i * 0.18).clamp(0.0, 1.0);
      if (k <= 0 || k >= 1) continue;
      canvas.drawCircle(
        mouth,
        crateWidth * (0.4 + 1.4 * Curves.easeOut.transform(k)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = crateWidth * 0.03 * (1 - k) + 1
          ..color = Color.lerp(
            colour,
            Colors.white,
            0.5,
          )!.withValues(alpha: 1 - k),
      );
    }
  }

  @override
  bool shouldRepaint(CrateBayPainter old) => true;
}
