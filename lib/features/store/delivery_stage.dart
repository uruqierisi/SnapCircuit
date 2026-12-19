import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:snap_circuit/features/rewards/scene_frame.dart';

/// Where the delivery happens on a [size] screen (Phase 18C Part 2): the
/// workshop art fills the top with its counter at 47 % of the height,
/// the delivery machine stands on the counter's left, and the items land
/// in [slot]s along the counter to its right.
@immutable
class DeliveryLayout {
  const DeliveryLayout._({
    required this.art,
    required this.counterY,
    required this.machine,
    required this.hatch,
    required this.beltEnd,
    required this.item,
    required this.units,
    required this.width,
  });

  factory DeliveryLayout.of(Size size, int units) {
    const aspect = SceneFixtures.workshopAspect;
    const counter = SceneFixtures.workshopCounter;
    final counterY = size.height * 0.47;
    final h = math.max(size.width / aspect, counterY / counter);
    final w = h * aspect;
    final art = Rect.fromLTWH(
      (size.width - w) / 2,
      counterY - counter * h,
      w,
      h,
    );
    final m = math.min(size.width * 0.44, 190.0);
    // The machine art's feet are at 91 % of its height, its belt end at
    // (0.9, 0.74).
    final machine = Rect.fromLTWH(
      size.width * 0.03,
      counterY + m * 0.02 - m * 0.91,
      m,
      m,
    );
    final hatch = machine.topLeft + Offset(m * 0.8, m * 0.76);
    final beltEnd = machine.topLeft + Offset(m * 0.95, m * 0.78);
    final perRow = math.min(units, 4).clamp(1, 4);
    final room = size.width - beltEnd.dx - 12;
    final item = math.min(60.0, room / perRow);
    return DeliveryLayout._(
      art: art,
      counterY: counterY,
      machine: machine,
      hatch: hatch,
      beltEnd: beltEnd,
      item: item,
      units: units,
      width: size.width,
    );
  }

  final Rect art;

  /// Where items rest (screen y of the counter top).
  final double counterY;
  final Rect machine;

  /// The machine's hatch and the far end of its conveyor belt.
  final Offset hatch;
  final Offset beltEnd;

  /// Item size on the counter.
  final double item;
  final int units;
  final double width;

  /// The resting point (bottom centre) of unit [i]: a row of up to four
  /// along the counter, a second row slightly in front.
  Offset slot(int i) {
    final row = i ~/ 4;
    final inRow = math.min(4, units - row * 4);
    final col = i % 4;
    final left = beltEnd.dx + 6;
    final span = width - 12 - left;
    final x = left + span * (col + 0.5) / math.max(inRow, 1);
    return Offset(x - row * item * 0.3, counterY + row * item * 0.42);
  }
}

/// The delivery machine powering on (a glow behind it), its conveyor
/// running (light streaks along the belt while items move) and a soft
/// contact shadow under every landed item.
class DeliveryStagePainter extends CustomPainter {
  DeliveryStagePainter({
    required this.layout,
    required this.t,
    required this.colour,
    required this.shadow,
  });

  final DeliveryLayout layout;
  final double t;
  final Color colour;
  final Color shadow;

  @override
  void paint(Canvas canvas, Size size) {
    final l = layout;
    final power = (t / 0.14).clamp(0.0, 1.0);
    final m = l.machine;
    canvas.drawOval(
      Rect.fromCenter(
        center: m.center,
        width: m.width * 1.5,
        height: m.height * 1.1,
      ),
      Paint()
        ..shader = RadialGradient(
          colors: [
            colour.withValues(alpha: 0.4 * power),
            colour.withValues(alpha: 0),
          ],
        ).createShader(m.inflate(m.width * 0.3)),
    );
    // Contact shadow of the machine on the counter.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(m.center.dx, l.counterY),
        width: m.width * 0.8,
        height: m.width * 0.12,
      ),
      Paint()
        ..color = shadow.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    _belt(canvas, power);
  }

  /// Streaks travelling along the belt while the run is delivering.
  void _belt(Canvas canvas, double power) {
    final running = t < 0.7 ? power : math.max(0.0, 1 - (t - 0.7) / 0.1);
    if (running <= 0) return;
    final a = layout.hatch;
    final b = layout.beltEnd;
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.5;
    for (var i = 0; i < 3; i++) {
      final k = (t * 9 + i / 3) % 1;
      final p = Offset.lerp(a, b, k) ?? b;
      final q = Offset.lerp(a, b, math.max(0, k - 0.18)) ?? a;
      paint.color = colour.withValues(alpha: 0.9 * running * (1 - k * 0.5));
      canvas.drawLine(q, p, paint);
    }
  }

  @override
  bool shouldRepaint(DeliveryStagePainter old) =>
      old.t != t || old.layout != layout || old.colour != colour;
}
