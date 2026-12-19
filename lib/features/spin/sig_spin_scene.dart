import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/features/rewards/scene_frame.dart';

/// Energy running through the generator chamber's conduits (Phase 18C):
/// up each side wall from the floor, then across into the ring. [flow]
/// 0…1 is how much energy runs (idle trickle → full spin), [charge] 0…1
/// sends the start-up surge from the floor to the ring once.
class SpinConduitPainter extends CustomPainter {
  SpinConduitPainter({
    required this.frame,
    required this.colour,
    required this.flow,
    required this.charge,
    required this.time,
  });

  final SceneFrame frame;
  final Color colour;
  final double flow;
  final double charge;
  final double time;

  List<Offset> _path(double x) {
    final f = frame;
    final ringEdge =
        SceneFixtures.spinRing.dx +
        (x < 0.5 ? -1 : 1) * SceneFixtures.spinRingOuter;
    return [
      f.at(x, SceneFixtures.spinConduitBottom),
      f.at(x, SceneFixtures.spinRing.dy),
      f.at(ringEdge, SceneFixtures.spinRing.dy),
    ];
  }

  static Offset _along(List<Offset> path, double k) {
    final a = (path[1] - path[0]).distance;
    final b = (path[2] - path[1]).distance;
    final d = k.clamp(0.0, 1.0) * (a + b);
    if (d <= a) return Offset.lerp(path[0], path[1], d / a)!;
    return Offset.lerp(path[1], path[2], (d - a) / b)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final r = frame.w(0.012);
    final glow = Paint()
      ..color = colour
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 1.6);
    final core = Paint()..color = Colors.white.withValues(alpha: 0.9);
    for (final x in SceneFixtures.spinConduits) {
      final path = _path(x);
      // The start-up surge: a bright head with a fading tail.
      if (charge > 0 && charge < 1) {
        for (var i = 0; i < 6; i++) {
          final k = charge - i * 0.04;
          if (k < 0) break;
          final a = 1 - i / 6;
          canvas.drawCircle(
            _along(path, k),
            r * (1.6 - i * 0.18),
            glow..color = colour.withValues(alpha: a),
          );
        }
        canvas.drawCircle(_along(path, charge), r * 0.7, core);
      }
      // The running flow: evenly spaced pulses, faster with [flow].
      final pulses = flow > 0.05 ? 5 : 1;
      final speed = 0.25 + 1.4 * flow;
      for (var i = 0; i < pulses; i++) {
        final k = (time * speed + i / pulses) % 1;
        final a =
            (flow > 0.05 ? 0.35 + 0.65 * flow : 0.35) * math.sin(k * math.pi);
        canvas.drawCircle(
          _along(path, k),
          r,
          glow..color = colour.withValues(alpha: a),
        );
      }
    }
  }

  @override
  bool shouldRepaint(SpinConduitPainter old) => true;
}

/// The chasing lamps on the ring's blue band. At idle a slow lap; while
/// the rotor runs they chase with its [speed]; [win] 0…1 flashes them all
/// gold together when the prize is decided.
class SpinBulbRingPainter extends CustomPainter {
  SpinBulbRingPainter({
    required this.frame,
    required this.energy,
    required this.gold,
    required this.phase,
    required this.speed,
    required this.win,
  });

  final SceneFrame frame;
  final Color energy;
  final Color gold;
  final double phase;
  final double speed;
  final double win;

  static const int bulbs = 28;

  @override
  void paint(Canvas canvas, Size size) {
    final c = frame.point(SceneFixtures.spinRing);
    final radius = frame.w(
      (SceneFixtures.spinRingInner + SceneFixtures.spinRingOuter) / 2,
    );
    final r = frame.w(0.0075);
    final head = (phase % 1) * bulbs;
    final glow = Paint()..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 2);
    final dot = Paint();
    for (var i = 0; i < bulbs; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / bulbs;
      final p = c + Offset(math.cos(a), math.sin(a)) * radius;
      final gap = (head - i) % bulbs;
      final chase = math.max(0.0, 1 - gap / (3 + 6 * speed));
      final on = math.max(chase * (0.45 + 0.55 * speed), 0.12);
      final level = win > 0 ? math.max(on, win) : on;
      final colour = Color.lerp(energy, gold, win)!;
      canvas
        ..drawCircle(
          p,
          r * 2.2,
          glow..color = colour.withValues(alpha: 0.6 * level),
        )
        ..drawCircle(
          p,
          r,
          dot
            ..color = Color.lerp(
              colour.withValues(alpha: 0.35),
              Colors.white,
              level * 0.85,
            )!,
        );
    }
  }

  @override
  bool shouldRepaint(SpinBulbRingPainter old) => true;
}

/// A cone of light from the ceiling onto the prize plinth, and a ring
/// burst on the plinth top when the prize lands ([burst] 0…1).
class SpinSpotlightPainter extends CustomPainter {
  SpinSpotlightPainter({
    required this.frame,
    required this.colour,
    required this.k,
    required this.burst,
  });

  final SceneFrame frame;
  final Color colour;
  final double k;
  final double burst;

  @override
  void paint(Canvas canvas, Size size) {
    if (k <= 0) return;
    final top = frame.point(SceneFixtures.spinRing);
    final base = frame.point(SceneFixtures.spinPlinth);
    final half = frame.w(SceneFixtures.spinPlinthWidth) / 2;
    final cone = Path()
      ..moveTo(top.dx - half * 0.25, top.dy)
      ..lineTo(top.dx + half * 0.25, top.dy)
      ..lineTo(base.dx + half, base.dy)
      ..lineTo(base.dx - half, base.dy)
      ..close();
    canvas.drawPath(
      cone,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            colour.withValues(alpha: 0),
            colour.withValues(alpha: 0.32 * k),
          ],
        ).createShader(cone.getBounds()),
    );
    final pool = Rect.fromCenter(
      center: base,
      width: half * 2.1,
      height: half * 0.5,
    );
    canvas.drawOval(
      pool,
      Paint()
        ..color = colour.withValues(alpha: 0.45 * k)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, half * 0.12),
    );
    if (burst > 0 && burst < 1) {
      final ring = Rect.fromCenter(
        center: base,
        width: half * (1 + 1.6 * burst) * 2,
        height: half * (1 + 1.6 * burst) * 0.5,
      );
      canvas.drawOval(
        ring,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.8 * (1 - burst))
          ..style = PaintingStyle.stroke
          ..strokeWidth = half * 0.05 * (1 - burst) + 1,
      );
    }
  }

  @override
  bool shouldRepaint(SpinSpotlightPainter old) =>
      old.k != k || old.burst != burst;
}

/// Motion streaks over the rotor at speed: faint arcs that turn with it,
/// so a fast wheel reads as fast in any single frame.
class SpinStreakPainter extends CustomPainter {
  SpinStreakPainter({
    required this.angle,
    required this.speed,
    required this.colour,
  });

  final double angle;
  final double speed;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    if (speed < 0.2) return;
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final a = (speed - 0.2) / 0.8;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 9; i++) {
      final radius = r * (0.32 + 0.07 * i);
      final start = angle + i * 2.1;
      paint
        ..strokeWidth = r * 0.035
        ..color = colour.withValues(alpha: 0.22 * a);
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: radius),
        start,
        1.1 + 0.9 * a,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(SpinStreakPainter old) => true;
}
