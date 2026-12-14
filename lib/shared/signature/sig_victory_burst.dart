import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/rendering.dart';
import 'package:snap_circuit/app/theme/cosmetic_looks.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';

/// The CIRCUIT COMPLETE energy burst (Phase 17): expanding rings and
/// particles in the equipped victory style (Phase 17.9); harder levels
/// add lightning arcs. [k] runs 0…1 over the burst.
class SigVictoryBurst extends CustomPainter {
  SigVictoryBurst({
    required this.k,
    required this.accent,
    required this.prestige,
    this.style = VictoryStyle.classic,
    this.colours = const [],
    this.centreY = 0.42,
  });

  final double k;
  final Color accent;
  final LevelPrestige prestige;
  final VictoryStyle style;

  /// Particle colours (cycled); the accent when empty.
  final List<Color> colours;

  /// Vertical centre as a fraction of the height.
  final double centreY;

  Color _colour(int i) =>
      colours.isEmpty ? accent : colours[i % colours.length];

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height * centreY);
    final reach = size.shortestSide * 0.62;
    final e = Curves.easeOutCubic.transform(k.clamp(0, 1));
    final fade = (1 - k).clamp(0.0, 1.0);
    final rings = style == VictoryStyle.rings ? 6 : 3;
    for (var ring = 0; ring < rings; ring++) {
      final r = reach * (e - ring * 0.1).clamp(0.0, 1.0);
      if (r <= 0) continue;
      canvas.drawCircle(
        centre,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (6 - ring * 0.9).clamp(1.5, 6)
          ..color = (style == VictoryStyle.rings ? _colour(ring) : accent)
              .withValues(alpha: 0.8 * fade),
      );
    }
    final count = 12 + prestige.index * 6;
    switch (style) {
      case VictoryStyle.classic || VictoryStyle.rings:
        _streaks(canvas, centre, reach, e, fade, count);
      case VictoryStyle.storm:
        _bolts(canvas, centre, reach, e, fade, 7 + prestige.index * 2, 2.6);
      case VictoryStyle.confetti:
        _confetti(canvas, centre, reach, e, fade, count + 10);
      case VictoryStyle.stars:
        _stars(canvas, centre, reach, e, fade, count);
    }
    if (prestige != LevelPrestige.normal) {
      _bolts(canvas, centre, reach, e, fade, prestige.index * 3, 0);
    }
  }

  void _streaks(Canvas c, Offset o, double reach, double e, double f, int n) {
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n;
      final d = Offset(math.cos(a), math.sin(a));
      c.drawLine(
        o + d * reach * e * 0.55,
        o + d * reach * e * 0.8,
        Paint()
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = _colour(i).withValues(alpha: f),
      );
    }
  }

  void _bolts(
    Canvas c,
    Offset o,
    double reach,
    double e,
    double f,
    int n,
    double extra,
  ) {
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n + k * 2;
      final path = Path()..moveTo(o.dx, o.dy);
      for (var s = 1; s <= 5; s++) {
        final jitter = (s.isEven ? 1 : -1) * 0.18;
        final d = Offset(math.cos(a + jitter), math.sin(a + jitter));
        final at = o + d * (reach * e * s / 5);
        path.lineTo(at.dx, at.dy);
      }
      final colour = extra > 0 ? _colour(i) : accent;
      if (extra > 0) {
        c.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5 + extra * 2
            ..color = colour.withValues(alpha: 0.25 * f),
        );
      }
      c.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round
          ..color = colour.withValues(alpha: 0.9 * f),
      );
    }
  }

  void _confetti(Canvas c, Offset o, double reach, double e, double f, int n) {
    for (var i = 0; i < n; i++) {
      final a = i * 2.39996; // golden angle: an even, natural spread
      final dist = reach * e * (0.45 + (i % 5) * 0.09);
      final fall = e * e * reach * 0.18;
      final at = o + Offset(math.cos(a), math.sin(a)) * dist + Offset(0, fall);
      c.save();
      c.translate(at.dx, at.dy);
      c.rotate(a + k * 9);
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 9, height: 5),
          const Radius.circular(1.5),
        ),
        Paint()..color = _colour(i).withValues(alpha: f),
      );
      c.restore();
    }
  }

  void _stars(Canvas c, Offset o, double reach, double e, double f, int n) {
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n + 0.2;
      final dist = reach * e * (0.5 + (i.isEven ? 0.22 : 0));
      final at = o + Offset(math.cos(a), math.sin(a)) * dist;
      final r = (i.isEven ? 9.0 : 6.0) * (0.6 + 0.4 * f);
      c.save();
      c.translate(at.dx - r, at.dy - r);
      c.scale(r * 2);
      c.drawPath(_star, Paint()..color = _colour(i).withValues(alpha: f));
      c.restore();
    }
  }

  /// A five-point star in the unit square.
  static final Path _star = () {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? 0.5 : 0.21;
      final a = -math.pi / 2 + i * math.pi / 5;
      final x = 0.5 + r * math.cos(a);
      final y = 0.5 + r * math.sin(a);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path..close();
  }();

  @override
  bool shouldRepaint(SigVictoryBurst old) =>
      old.k != k ||
      old.accent != accent ||
      old.style != style ||
      old.prestige != prestige;
}
