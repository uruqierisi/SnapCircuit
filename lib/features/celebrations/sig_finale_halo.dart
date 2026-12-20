import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:snap_circuit/features/celebrations/celebration_timeline.dart';

/// Campaign Complete only (Phase 18E): a gold halo and a slow orbit of
/// gold motes behind the Ultimate Circuit Core, lit from the ignite
/// moment, so the finale reads larger than any World Complete. Bounded
/// (a fixed number of motes, no allocation per mote); held still under
/// reduced motion.
class SigFinaleHaloPainter extends CustomPainter {
  SigFinaleHaloPainter({
    required this.gold,
    required this.t,
    required this.time,
    this.still = false,
  });

  final Color gold;
  final double t;
  final double time;
  final bool still;

  static const int motes = 18;

  /// Centre and radius of the halo, as fractions of the art box (on the
  /// Core of the world painter).
  static const Offset centre = Offset(0.5, 0.47);
  static const double radius = 0.4;

  @override
  void paint(Canvas canvas, Size size) {
    final k = CelebrationTimeline.lit(t);
    if (k <= 0) return;
    final c = Offset(size.width * centre.dx, size.height * centre.dy);
    final r = math.min(size.width, size.height) * radius;
    final clock = still ? 0.0 : time;
    canvas.drawCircle(
      c,
      r * 1.15,
      Paint()
        ..shader = RadialGradient(
          colors: [
            gold.withValues(alpha: 0.30 * k),
            gold.withValues(alpha: 0.10 * k),
            gold.withValues(alpha: 0),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r * 1.15)),
    );
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.025
      ..color = gold.withValues(alpha: 0.55 * k)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.02);
    canvas.drawCircle(c, r * (0.96 + 0.02 * math.sin(clock * 1.6)), ring);
    final dot = Paint()..color = gold.withValues(alpha: 0.85 * k);
    for (var i = 0; i < motes; i++) {
      final a = i / motes * math.pi * 2 + clock * (i.isEven ? 0.35 : -0.22);
      final rr = r * (i.isEven ? 1.06 : 0.9);
      final twinkle = 0.6 + 0.4 * math.sin(clock * 3 + i * 1.7);
      canvas.drawCircle(
        c + Offset(math.cos(a) * rr, math.sin(a) * rr * 0.92),
        r * 0.014 * (0.7 + twinkle),
        dot,
      );
    }
  }

  @override
  bool shouldRepaint(SigFinaleHaloPainter old) =>
      old.t != t || old.time != time || old.gold != gold || old.still != still;
}
