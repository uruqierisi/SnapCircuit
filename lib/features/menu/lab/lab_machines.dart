import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart';
import 'package:snap_circuit/app/theme/concepts/lab_palette.dart';
import 'package:snap_circuit/features/menu/lab/lab_layout.dart';

/// The lab's machinery: armoured conduits with current running through
/// them, the turbine generator, the battery bank and drifting sparks.
abstract final class LabMachines {
  /// Conduits under everything else; [metrics] are the measured
  /// [LabLayout.conduits].
  static void conduits(
    Canvas canvas,
    LabLayout l,
    LabPalette lab,
    List<PathMetric> metrics,
    double power,
    double t,
  ) {
    final u = l.u;
    for (final (i, m) in metrics.indexed) {
      final path = m.extractPath(0, m.length);
      canvas
        ..drawPath(
          path,
          Paint()
            ..color = lab.metalDark
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * 0.62
            ..strokeJoin = StrokeJoin.round,
        )
        ..drawPath(
          path,
          Paint()
            ..color = lab.metal
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * 0.42
            ..strokeJoin = StrokeJoin.round,
        )
        ..drawPath(
          path,
          Paint()
            ..color = lab.current.withValues(alpha: 0.35 + 0.4 * power)
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * 0.14
            ..strokeJoin = StrokeJoin.round,
        );
      // Pulses of current travelling along the conduit.
      final count = 3 + (power * 3).round();
      for (var k = 0; k < count; k++) {
        final along = ((t * 0.32 + k / count + i * 0.17) % 1) * m.length;
        final at = m.getTangentForOffset(along)?.position;
        if (at == null) continue;
        canvas
          ..drawCircle(
            at,
            u * 0.38,
            Paint()
              ..shader = RadialGradient(
                colors: [
                  lab.current.withValues(alpha: 0.85),
                  lab.current.withValues(alpha: 0),
                ],
              ).createShader(Rect.fromCircle(center: at, radius: u * 0.38)),
          )
          ..drawCircle(at, u * 0.09, Paint()..color = lab.currentHot);
      }
    }
  }

  /// The orange generator: a turbine spinning behind a round window.
  static void generator(
    Canvas canvas,
    LabLayout l,
    LabPalette lab,
    double power,
    double t,
  ) {
    final u = l.u;
    final c = l.generator;
    final box = Rect.fromCenter(center: c, width: u * 2.2, height: u * 2.4);
    canvas
      ..drawOval(
        Rect.fromCenter(
          center: Offset(c.dx, box.bottom),
          width: box.width * 1.2,
          height: u * 0.4,
        ),
        Paint()..color = lab.frame.withValues(alpha: 0.45),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(box, Radius.circular(u * 0.35)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [lab.machine, lab.machineShade],
          ).createShader(box),
      );
    // Vents on top.
    for (var k = 0; k < 3; k++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            box.left + u * 0.3 + k * u * 0.55,
            box.top + u * 0.2,
            u * 0.4,
            u * 0.12,
          ),
          Radius.circular(u * 0.05),
        ),
        Paint()..color = lab.machineShade,
      );
    }
    final hub = c.translate(0, u * 0.2);
    canvas
      ..drawCircle(hub, u * 0.82, Paint()..color = lab.frame)
      ..drawCircle(
        hub,
        u * 0.82,
        Paint()
          ..color = lab.metalLight
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.12,
      );
    final spin = t * (2.5 + 5 * power);
    for (var k = 0; k < 4; k++) {
      final a = spin + k * math.pi / 2;
      final blade = Path()
        ..moveTo(hub.dx, hub.dy)
        ..lineTo(hub.dx + math.cos(a) * u * 0.7, hub.dy + math.sin(a) * u * 0.7)
        ..lineTo(
          hub.dx + math.cos(a + 0.55) * u * 0.6,
          hub.dy + math.sin(a + 0.55) * u * 0.6,
        )
        ..close();
      canvas.drawPath(blade, Paint()..color = lab.current);
    }
    canvas.drawCircle(hub, u * 0.16, Paint()..color = lab.currentHot);
  }

  /// The battery bank: five cells that charge in sequence.
  static void batteries(Canvas canvas, LabLayout l, LabPalette lab, double t) {
    final u = l.u;
    final c = l.batteries;
    final bank = Rect.fromCenter(center: c, width: u * 1.6, height: u * 3);
    canvas
      ..drawOval(
        Rect.fromCenter(
          center: Offset(c.dx, bank.bottom),
          width: bank.width * 1.4,
          height: u * 0.4,
        ),
        Paint()..color = lab.frame.withValues(alpha: 0.45),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(bank, Radius.circular(u * 0.3)),
        Paint()..color = lab.tileWhite,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(c.dx - u * 0.3, bank.top - u * 0.25, u * 0.6, u * 0.3),
          Radius.circular(u * 0.08),
        ),
        Paint()..color = lab.metalDark,
      );
    final screen = bank.deflate(u * 0.22);
    canvas.drawRRect(
      RRect.fromRectAndRadius(screen, Radius.circular(u * 0.18)),
      Paint()..color = lab.robotFace,
    );
    final lit = (t * 1.4).floor() % 7;
    final cell = screen.height / 5;
    for (var k = 0; k < 5; k++) {
      final on = k < lit;
      final r = Rect.fromLTWH(
        screen.left + u * 0.12,
        screen.bottom - cell * (k + 1) + u * 0.06,
        screen.width - u * 0.24,
        cell - u * 0.12,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, Radius.circular(u * 0.06)),
        Paint()..color = on ? lab.lampOn : lab.lampOff,
      );
    }
  }

  /// Sparks drifting up from the reactor.
  static void sparks(
    Canvas canvas,
    LabLayout l,
    LabPalette lab,
    double power,
    double t,
  ) {
    final u = l.u;
    final base = l.reactorBase;
    final count = 10 + (power * 10).round();
    for (var i = 0; i < count; i++) {
      final speed = 0.08 + 0.1 * labNoise(i + 700);
      final life = (t * speed + labNoise(i + 800)) % 1;
      final x =
          base.dx +
          (labNoise(i + 900) - 0.5) * l.reactorRadius * 4 +
          math.sin(t + i) * u * 0.3;
      final y = base.dy - life * l.reactorHeight * 1.3;
      final a = math.sin(life * math.pi) * 0.8;
      canvas.drawCircle(
        Offset(x, y),
        u * (0.05 + 0.06 * labNoise(i + 1000)),
        Paint()..color = lab.current.withValues(alpha: a),
      );
    }
  }
}
