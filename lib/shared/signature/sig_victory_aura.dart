import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:snap_circuit/app/theme/victory_tones.dart';

/// Energy along the victory panel's top rim (Phase 18.11): a glint that
/// travels the rim (every win), lightning arcs that flicker up from it
/// ([arcs], hard and super hard) and embers rising ([embers]). With
/// [still] (reduced motion) only a steady glow line remains.
///
/// Cheap by design: a few paths per frame, no allocations beyond paints,
/// and it sits in its own repaint boundary.
class SigVictoryAura extends CustomPainter {
  SigVictoryAura({
    required this.tone,
    required this.rimY,
    required this.time,
    required this.arcs,
    required this.embers,
    required this.fade,
    this.still = false,
  });

  final VictoryTone tone;

  /// Height of the rim in the painted area.
  final double rimY;

  /// Seconds, from the screen's clock.
  final double time;
  final int arcs;
  final int embers;

  /// 0…1 entrance of the effect.
  final double fade;
  final bool still;

  @override
  void paint(Canvas canvas, Size size) {
    if (fade <= 0) return;
    final w = size.width;
    final glow = Paint()
      ..shader = LinearGradient(
        colors: [
          tone.bright.withValues(alpha: 0),
          tone.bright.withValues(alpha: 0.55 * fade),
          tone.bright.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromLTWH(0, rimY - 3, w, 6))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawRect(Rect.fromLTWH(w * 0.08, rimY - 3, w * 0.84, 6), glow);
    if (still) return;
    _glint(canvas, w);
    for (var i = 0; i < arcs; i++) {
      _arc(canvas, w, i);
    }
    for (var i = 0; i < embers; i++) {
      _ember(canvas, w, i);
    }
  }

  void _glint(Canvas canvas, double w) {
    final x = ((time * 0.45) % 1.6 - 0.3) * w;
    final rect = Rect.fromCenter(
      center: Offset(x, rimY),
      width: 140,
      height: 8,
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: [
            tone.second.withValues(alpha: 0),
            tone.second.withValues(alpha: 0.9 * fade),
            tone.second.withValues(alpha: 0),
          ],
        ).createShader(rect)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
  }

  /// A short lightning arc; it flickers on and off on its own rhythm and
  /// takes a new shape twelve times a second.
  void _arc(Canvas canvas, double w, int i) {
    final on = math.sin(time * (5.3 + i * 1.7) + i * 2.1);
    if (on < -0.15) return;
    final frame = (time * 12).floor();
    final x0 = w * (0.12 + 0.76 * (i + 0.5) / arcs);
    final height = 26 + 26 * _hash(i, frame, 0);
    final path = Path()..moveTo(x0, rimY);
    const steps = 4;
    for (var s = 1; s <= steps; s++) {
      final k = s / steps;
      path.lineTo(x0 + (_hash(i, frame, s) - 0.5) * 22, rimY - height * k);
    }
    final colour = i.isEven ? tone.bright : tone.second;
    final alpha = (0.55 + 0.45 * on.clamp(0.0, 1.0)) * fade;
    canvas
      ..drawPath(
        path,
        Paint()
          ..color = colour.withValues(alpha: 0.5 * alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      )
      ..drawPath(
        path,
        Paint()
          ..color = colour.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
  }

  void _ember(Canvas canvas, double w, int i) {
    final k = (time * 0.5 + i * 0.61) % 1;
    final x = w * (0.1 + 0.8 * _hash(i, 7, 3)) + math.sin(time * 2 + i) * 6;
    final y = rimY - k * 70;
    final colour = i.isEven ? tone.bright : tone.second;
    canvas.drawCircle(
      Offset(x, y),
      2.2 + 1.8 * (1 - k),
      Paint()..color = colour.withValues(alpha: (1 - k) * 0.85 * fade),
    );
  }

  /// Deterministic 0…1 noise, so every frame and test draws the same.
  static double _hash(int a, int b, int c) {
    final n = math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453;
    return n - n.floorToDouble();
  }

  @override
  bool shouldRepaint(SigVictoryAura old) =>
      old.time != time ||
      old.fade != fade ||
      old.tone != tone ||
      old.still != still ||
      old.rimY != rimY;
}
