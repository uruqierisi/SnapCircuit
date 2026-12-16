import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';

/// Soft cloud wisps drifting slowly across the Home sky (Phase 18.11):
/// a few blurred puffs per cloud, each cloud at its own height and speed,
/// wrapping round seamlessly. [front] draws the fainter, faster layer
/// that passes in front of the island's base.
class IslandCloudsPainter extends CustomPainter {
  IslandCloudsPainter({
    required this.time,
    required this.night,
    this.front = false,
  }) : super(repaint: time);

  final ValueListenable<double> time;
  final bool night;
  final bool front;

  /// (height share, width share, speed in widths per minute, phase).
  static const List<(double, double, double, double)> _back = [
    (0.16, 0.42, 0.9, 0.1),
    (0.30, 0.30, 1.3, 0.55),
    (0.46, 0.36, 0.7, 0.8),
  ];
  static const List<(double, double, double, double)> _front = [
    (0.80, 0.5, 1.8, 0.3),
    (0.90, 0.34, 2.3, 0.75),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final colour = night ? ArtTones.cloudNight : ArtTones.cloudDay;
    final alpha = front ? (night ? 0.12 : 0.28) : (night ? 0.16 : 0.42);
    final span = size.width * 1.6;
    for (final (y, w, speed, phase) in front ? _front : _back) {
      final width = size.width * w;
      final x =
          (phase * span + t / 60 * speed * size.width) % span -
          width -
          size.width * 0.05;
      _cloud(
        canvas,
        Offset(x, size.height * y),
        width,
        colour.withValues(alpha: alpha),
      );
    }
  }

  /// Five overlapping blurred puffs, flatter at the base.
  void _cloud(Canvas canvas, Offset left, double width, Color colour) {
    final paint = Paint()
      ..color = colour
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 0.06);
    final h = width * 0.22;
    for (var i = 0; i < 5; i++) {
      final k = i / 4;
      final lift = math.sin(k * math.pi) * h * 0.55;
      canvas.drawOval(
        Rect.fromCenter(
          center: left + Offset(width * (0.15 + 0.7 * k), -lift),
          width: width * 0.36,
          height: h * (0.8 + 0.5 * math.sin(k * math.pi)),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(IslandCloudsPainter old) =>
      old.night != night || old.front != front || old.time != time;
}
