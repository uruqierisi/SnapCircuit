import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:snap_circuit/app/theme/concepts/lab_palette.dart';
import 'package:snap_circuit/features/menu/lab/lab_layout.dart';

/// The power core at the centre of the lab: a glass column of plasma in
/// cobalt-and-white cladding, orbited by charge rings, crowned by an
/// emitter that arcs current. Its brightness and ring count follow the
/// campaign ([LabProgress]); its base shows the current sector's ten
/// levels as lamps.
abstract final class LabReactor {
  static void paint(
    Canvas canvas,
    LabLayout l,
    LabPalette lab,
    LabProgress progress,
    int sectorLit,
    double t,
  ) {
    final base = l.reactorBase;
    final r = l.reactorRadius;
    final hgt = l.reactorHeight;
    final power = 0.45 + 0.55 * progress.charge;
    final tubeTop = base.dy - hgt * 0.86;
    final tubeBottom = base.dy - hgt * 0.2;
    final tube = Rect.fromLTRB(base.dx - r, tubeTop, base.dx + r, tubeBottom);
    _halo(canvas, tube.center, hgt * 0.75, lab, power, t);
    _pedestal(canvas, l, lab, sectorLit, t);
    _pillars(canvas, l, lab, tube);
    _plasma(canvas, l, lab, tube, power, t);
    _rings(canvas, l, lab, tube, progress.rings, t);
    _cap(canvas, l, lab, tube, power, t);
  }

  static void _halo(
    Canvas canvas,
    Offset c,
    double radius,
    LabPalette lab,
    double power,
    double t,
  ) {
    final pulse = 0.85 + 0.15 * math.sin(t * 2.2);
    final a = 0.55 * lab.glowStrength * power * pulse;
    canvas.drawCircle(
      c,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            lab.current.withValues(alpha: a),
            lab.plasma.withValues(alpha: a * 0.35),
            lab.current.withValues(alpha: 0),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(Rect.fromCircle(center: c, radius: radius)),
    );
  }

  static void _pedestal(
    Canvas canvas,
    LabLayout l,
    LabPalette lab,
    int sectorLit,
    double t,
  ) {
    final base = l.reactorBase;
    final r = l.reactorRadius;
    final u = l.u;
    // Three stacked steel tiers.
    for (var i = 0; i < 3; i++) {
      final w = r * (3.1 - i * 0.45);
      final top = base.dy - u * (0.55 + i * 0.5);
      final tier = Rect.fromLTWH(base.dx - w / 2, top, w, u * 0.62);
      canvas.drawRRect(
        RRect.fromRectAndRadius(tier, Radius.circular(u * 0.25)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [lab.metalLight, lab.metal, lab.metalDark],
          ).createShader(tier),
      );
    }
    // Floor shadow.
    canvas.drawOval(
      Rect.fromCenter(
        center: base.translate(0, u * 0.12),
        width: r * 3.6,
        height: u * 0.6,
      ),
      Paint()..color = lab.frame.withValues(alpha: 0.5),
    );
    // Ten lamps: the current sector's levels.
    final lampW = r * 2.4 / 10;
    for (var i = 0; i < 10; i++) {
      final on = i < sectorLit;
      final c = Offset(
        base.dx - r * 1.2 + lampW * (i + 0.5),
        base.dy - u * 0.25,
      );
      final blink = !on && i == sectorLit && math.sin(t * 5) > 0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: lampW * 0.62, height: u * 0.18),
          Radius.circular(u * 0.06),
        ),
        Paint()
          ..color = on
              ? lab.current
              : blink
              ? lab.machine
              : lab.lampOff,
      );
    }
  }

  static void _pillars(Canvas canvas, LabLayout l, LabPalette lab, Rect tube) {
    final u = l.u;
    for (final side in [-1.0, 1.0]) {
      final x = tube.center.dx + side * (tube.width / 2 + u * 0.42);
      final pillar = Rect.fromCenter(
        center: Offset(x, tube.center.dy),
        width: u * 0.62,
        height: tube.height + u * 0.9,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(pillar, Radius.circular(u * 0.2)),
        Paint()..color = lab.tileBlue,
      );
      // White cladding plates with chamfers, like the icon's tiles.
      for (var k = 0; k < 3; k++) {
        final plate = Rect.fromLTWH(
          pillar.left + u * 0.1,
          pillar.top + u * 0.2 + k * pillar.height / 3,
          pillar.width - u * 0.2,
          pillar.height / 3 - u * 0.3,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(plate, Radius.circular(u * 0.12)),
          Paint()..color = k == 1 ? lab.tileWhite : lab.tileBlue,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(plate, Radius.circular(u * 0.12)),
          Paint()
            ..color = lab.frame.withValues(alpha: 0.5)
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * 0.04,
        );
      }
    }
  }

  static void _plasma(
    Canvas canvas,
    LabLayout l,
    LabPalette lab,
    Rect tube,
    double power,
    double t,
  ) {
    final u = l.u;
    final glass = RRect.fromRectAndRadius(
      tube,
      Radius.circular(tube.width / 2),
    );
    canvas
      ..drawRRect(glass, Paint()..color = lab.frame)
      ..save()
      ..clipRRect(glass);
    canvas.drawRect(
      tube,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            lab.plasma.withValues(alpha: 0.9 * power),
            lab.current.withValues(alpha: power),
            lab.plasma.withValues(alpha: 0.8 * power),
          ],
        ).createShader(tube),
    );
    // Rising waves of current.
    for (var k = 0; k < 4; k++) {
      final phase = (t * 0.55 + k / 4) % 1;
      final y = tube.bottom - phase * tube.height;
      final wave = Path()..moveTo(tube.left, y);
      for (var x = 0.0; x <= 1.0; x += 0.1) {
        wave.lineTo(
          tube.left + x * tube.width,
          y + math.sin(x * math.pi * 2 + t * 3 + k) * u * 0.18,
        );
      }
      canvas.drawPath(
        wave,
        Paint()
          ..color = lab.currentHot.withValues(
            alpha: 0.55 * math.sin(phase * math.pi),
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.09,
      );
    }
    // The white-hot core filament, flickering.
    final flicker = 0.8 + 0.2 * math.sin(t * 17) * math.sin(t * 7.3);
    canvas
      ..drawRect(
        Rect.fromCenter(
          center: tube.center,
          width: u * 0.3,
          height: tube.height,
        ),
        Paint()..color = lab.currentHot.withValues(alpha: 0.55 * flicker),
      )
      ..drawRect(
        Rect.fromCenter(
          center: tube.center,
          width: u * 0.1,
          height: tube.height,
        ),
        Paint()..color = lab.currentHot.withValues(alpha: flicker),
      )
      ..restore();
    // Glass highlight.
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            tube.left + tube.width * 0.16,
            tube.top + u * 0.4,
            tube.width * 0.14,
            tube.height - u * 0.8,
          ),
          Radius.circular(u * 0.1),
        ),
        Paint()..color = lab.currentHot.withValues(alpha: 0.35),
      )
      ..drawRRect(
        glass,
        Paint()
          ..color = lab.glass
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.1,
      );
  }

  static void _rings(
    Canvas canvas,
    LabLayout l,
    LabPalette lab,
    Rect tube,
    int count,
    double t,
  ) {
    final u = l.u;
    for (var i = 0; i < count; i++) {
      final y = tube.bottom - tube.height * (0.18 + 0.64 * (i + 0.5) / count);
      final ring = Rect.fromCenter(
        center: Offset(tube.center.dx, y),
        width: tube.width * 2.2,
        height: u * 0.7,
      );
      canvas.drawOval(
        ring,
        Paint()
          ..color = lab.machine
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.16,
      );
      canvas.drawOval(
        ring,
        Paint()
          ..color = lab.currentHot.withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.04,
      );
      // A spark riding each ring, alternating direction.
      final a = t * (1.6 + i * 0.4) * (i.isEven ? 1 : -1) + i;
      final spark = Offset(
        ring.center.dx + math.cos(a) * ring.width / 2,
        ring.center.dy + math.sin(a) * ring.height / 2,
      );
      final front = math.sin(a) > 0;
      canvas
        ..drawCircle(
          spark,
          u * 0.42,
          Paint()
            ..shader = RadialGradient(
              colors: [
                lab.current.withValues(alpha: front ? 0.9 : 0.35),
                lab.current.withValues(alpha: 0),
              ],
            ).createShader(Rect.fromCircle(center: spark, radius: u * 0.42)),
        )
        ..drawCircle(
          spark,
          u * 0.1,
          Paint()..color = lab.currentHot.withValues(alpha: front ? 1 : 0.5),
        );
    }
  }

  static void _cap(
    Canvas canvas,
    LabLayout l,
    LabPalette lab,
    Rect tube,
    double power,
    double t,
  ) {
    final u = l.u;
    final top = tube.top;
    final cap = Rect.fromCenter(
      center: Offset(tube.center.dx, top),
      width: tube.width * 2.3,
      height: u * 0.85,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(cap, Radius.circular(u * 0.35)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [lab.metalLight, lab.metal, lab.metalDark],
        ).createShader(cap),
    );
    // The emitter sphere.
    final orb = Offset(tube.center.dx, top - u * 0.75);
    canvas
      ..drawRect(
        Rect.fromCenter(
          center: Offset(orb.dx, top - u * 0.35),
          width: u * 0.3,
          height: u * 0.6,
        ),
        Paint()..color = lab.metalDark,
      )
      ..drawCircle(
        orb,
        u * 0.95,
        Paint()
          ..shader = RadialGradient(
            colors: [
              lab.current.withValues(alpha: 0.7 * lab.glowStrength),
              lab.current.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: orb, radius: u * 0.95)),
      )
      ..drawCircle(orb, u * 0.38, Paint()..color = lab.current)
      ..drawCircle(orb, u * 0.2, Paint()..color = lab.currentHot);
    // Arcs jump from the emitter now and then.
    final burst = math.sin(t * 2.7) * math.sin(t * 4.1);
    if (burst > 0.35 * (1.4 - power)) {
      for (final side in [-1.0, 1.0]) {
        final arc = Path()..moveTo(orb.dx, orb.dy);
        for (var k = 1; k <= 5; k++) {
          final jitter = labNoise((t * 20).floor() * 7 + k * 3 + side.toInt());
          arc.lineTo(
            orb.dx + side * u * 0.42 * k,
            orb.dy + (jitter - 0.5) * u * 0.7 + k * u * 0.15,
          );
        }
        canvas
          ..drawPath(
            arc,
            Paint()
              ..color = lab.current.withValues(alpha: 0.6)
              ..style = PaintingStyle.stroke
              ..strokeWidth = u * 0.16,
          )
          ..drawPath(
            arc,
            Paint()
              ..color = lab.currentHot
              ..style = PaintingStyle.stroke
              ..strokeWidth = u * 0.05,
          );
      }
    }
  }
}
