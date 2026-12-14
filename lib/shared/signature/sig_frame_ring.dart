import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:snap_circuit/app/theme/cosmetic_looks.dart';

/// Draws a profile frame ring (Phase 17.9) of [radius] around [centre]:
/// a two-tone sweep with the frame's pattern, a bright rim and a small
/// light catch, so it reads as a crafted metal or ceramic part.
void paintFrameRing(
  Canvas canvas,
  Offset centre,
  double radius,
  FrameLook look, {
  double spin = 0,
}) {
  final width = radius * 0.16;
  final rect = Rect.fromCircle(center: centre, radius: radius);
  final sweep = SweepGradient(
    colors: [look.a, look.b, look.a, look.b, look.a],
    transform: GradientRotation(spin),
  ).createShader(rect);
  final base = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..shader = sweep;
  switch (look.pattern) {
    case FramePattern.solid:
      canvas.drawCircle(centre, radius, base);
    case FramePattern.double:
      canvas.drawCircle(centre, radius, base..strokeWidth = width * 0.55);
      canvas.drawCircle(
        centre,
        radius - width * 0.9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * 0.35
          ..shader = sweep,
      );
    case FramePattern.dashed:
      _segments(canvas, rect, base, 16, 0.62, spin);
    case FramePattern.dotted:
      canvas.drawCircle(centre, radius, base..strokeWidth = width * 0.45);
      for (var i = 0; i < 12; i++) {
        final a = spin + i * math.pi / 6;
        canvas.drawCircle(
          centre + Offset(math.cos(a), math.sin(a)) * radius,
          width * 0.42,
          Paint()..color = look.a,
        );
      }
    case FramePattern.notched:
      canvas.drawCircle(centre, radius, base);
      for (var i = 0; i < 4; i++) {
        final a = spin + math.pi / 4 + i * math.pi / 2;
        final at = centre + Offset(math.cos(a), math.sin(a)) * radius;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: at,
              width: width * 1.3,
              height: width * 1.3,
            ),
            Radius.circular(width * 0.3),
          ),
          Paint()..color = look.b,
        );
      }
  }
  // Rim light: a thin bright arc on the upper left.
  canvas.drawArc(
    rect.deflate(width * 0.15),
    math.pi * 1.05,
    math.pi * 0.45,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width * 0.22
      ..color = look.a.withValues(alpha: 0.85),
  );
}

void _segments(
  Canvas canvas,
  Rect rect,
  Paint paint,
  int count,
  double fill,
  double spin,
) {
  final step = 2 * math.pi / count;
  for (var i = 0; i < count; i++) {
    canvas.drawArc(rect, spin + i * step, step * fill, false, paint);
  }
}
