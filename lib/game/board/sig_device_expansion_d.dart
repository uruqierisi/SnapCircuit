import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/board/sig_device_expansion_a.dart';

/// Phase 17 expansion devices, part 4 (D-072).
abstract final class SigDeviceExpansionD {
  static double _ramp(DeviceInk x, double d) => SigDeviceExpansionA.ramp(x, d);

  static void _rod(DeviceInk x, Offset a, Offset b, double w, Color c) =>
      SigDeviceExpansionA.rod(x, a, b, w, c);

  /// Precision laser: a banded emitter barrel on a tripod. Off: dark
  /// lens, no beam. On: the beam shoots out to full length, hits a bright
  /// spot and the lens throws a four-point glint.
  static void laserEmitter(DeviceInk x) {
    final p = x.p;
    const hub = Offset(-0.18, 0.14);
    for (final fx in const [-0.7, -0.18, 0.34]) {
      _rod(x, hub, Offset(fx, 0.82), 0.07, x.graphite);
    }
    x.solid(DeviceInk.rr(-0.32, -0.04, 0.28, 0.2, 0.05), x.graphite);
    const y = -0.24;
    final k = _ramp(x, 0.25) * x.lit;
    if (k > 0) {
      final end = Offset(0.36 + 0.54 * k, y);
      x.glow(Offset(0.36 + 0.27 * k, y), 0.5, x.energy, x.lit * 0.5);
      SigDeviceExpansionA.beam(
        x,
        Path()
          ..moveTo(0.36, y)
          ..lineTo(end.dx, end.dy),
        x.lit,
        width: 0.15,
      );
      x.glow(end, 0.22, p.core, k);
    }
    x.solid(DeviceInk.rr(-0.86, -0.46, 1.04, 0.44, 0.14), x.shell, light: 0.35);
    for (final bx in const [-0.62, -0.42]) {
      x.c.drawRect(Rect.fromLTWH(bx, -0.44, 0.08, 0.4), x.fill(x.graphite));
    }
    x.solid(DeviceInk.rr(0.14, -0.4, 0.2, 0.32, 0.04), x.graphite);
    const lens = Offset(0.34, y);
    SigDeviceExpansionA.pane(x, DeviceInk.circle(lens.dx, lens.dy, 0.09), k);
    if (k > 0) {
      final g = x.line(p.core.withValues(alpha: x.lit), 0.035);
      final twinkle = 0.18 + 0.05 * math.sin(x.t * 7);
      x.c
        ..drawLine(lens - Offset(twinkle, 0), lens + Offset(twinkle, 0), g)
        ..drawLine(lens - Offset(0, twinkle), lens + Offset(0, twinkle), g);
    }
    x.led(const Offset(-0.2, -0.24), 0.065);
    x.streak(const Offset(-0.74, -0.36), const Offset(0, -0.36), width: 0.05);
  }

  /// Maintenance mech: a stocky two-legged walker with shoulder pods,
  /// hazard chevrons and a wide visor. Off: it slumps with a dark visor.
  /// On: it straightens, the visor lights with a scanning eye and it
  /// shifts its weight from leg to leg.
  static void maintenanceMech(DeviceInk x) {
    final p = x.p;
    final boot = SigDeviceExpansionA.ease(_ramp(x, 0.5)) * x.lit;
    final shift = x.on ? math.sin(x.s.running * 1.6) * 0.06 * boot : 0.0;
    final sag = 0.08 * (1 - boot);
    final limb = DeviceInk.mix(x.graphite, p.shellShade, 0.3);
    for (final sx in const [-1.0, 1.0]) {
      final bend = 0.08 + sag + sx * shift * 0.6;
      final hip = Offset(sx * 0.3 + shift, 0.24 + sag);
      final knee = Offset(sx * (0.36 + bend), 0.5);
      _rod(x, hip, knee, 0.15, limb);
      _rod(x, knee, Offset(sx * 0.36, 0.74), 0.13, limb);
      x.solid(
        DeviceInk.rr(sx * 0.36 - 0.22, 0.7, 0.44, 0.15, 0.06),
        x.graphite,
      );
    }
    x.c
      ..save()
      ..translate(shift, sag);
    for (final sx in const [-1.0, 1.0]) {
      _rod(x, Offset(sx * 0.74, -0.1), Offset(sx * 0.78, 0.3), 0.1, limb);
      x.solid(DeviceInk.circle(sx * 0.78, 0.34, 0.1), x.graphite);
    }
    final hull = DeviceInk.rr(-0.6, -0.6, 1.2, 0.88, 0.24);
    x.solid(hull, x.shell, light: 0.35, shade: 0.22);
    x.c
      ..save()
      ..clipPath(hull);
    x.c.drawRect(
      const Rect.fromLTRB(-0.6, 0.06, 0.6, 0.28),
      x.fill(p.materials[4]),
    );
    for (var i = -3; i < 4; i++) {
      final dx = i * 0.2;
      x.c.drawLine(
        Offset(dx, 0.28),
        Offset(dx + 0.12, 0.06),
        x.line(x.ink, 0.06),
      );
    }
    x.c.restore();
    x.c.drawPath(hull, x.line(x.ink, DeviceInk.inkWidth));
    for (final sx in const [-1.0, 1.0]) {
      x.solid(
        DeviceInk.rr(sx * 0.76 - 0.14, -0.56, 0.28, 0.5, 0.1),
        x.graphite,
      );
    }
    final visor = DeviceInk.rr(-0.42, -0.42, 0.84, 0.26, 0.12);
    SigDeviceExpansionA.pane(x, visor, 0.5 * boot);
    if (boot > 0) {
      final ex = math.sin(x.t * 2.2) * 0.24;
      x.glow(Offset(ex, -0.29), 0.3, x.energy, boot);
      x.c.drawRRect(
        RRect.fromLTRBR(
          ex - 0.16,
          -0.35,
          ex + 0.16,
          -0.23,
          const Radius.circular(0.04),
        ),
        x.fill(DeviceInk.mix(x.energy, p.core, 0.5).withValues(alpha: boot)),
      );
    }
    x.led(const Offset(0.4, -0.04), 0.05);
    x.streak(const Offset(-0.46, -0.52), const Offset(-0.1, -0.54), alpha: 0.5);
    x.c.restore();
  }

  /// Plasma turbine: a tapered jet nacelle on a pylon, seen from the
  /// front three-quarter. Off: a dark intake with parked blades. On: the
  /// intake disc glows, the blades blur up to speed and the nozzle
  /// exhausts a short plume.
  static void plasmaTurbine(DeviceInk x) {
    final p = x.p;
    _rod(x, const Offset(0.1, 0.3), const Offset(0.1, 0.72), 0.12, x.graphite);
    x.solid(DeviceInk.rr(-0.4, 0.68, 1.0, 0.16, 0.06), x.graphite);
    final sp = SigDeviceExpansionA.speed(x, 0.5);
    if (x.on) {
      final flick = 0.85 + 0.15 * math.sin(x.t * 30);
      x.c.drawPath(
        DeviceInk.poly([
          const Offset(0.8, -0.24),
          Offset(0.8 + 0.3 * sp * flick, -0.06),
          const Offset(0.8, 0.12),
        ]),
        x.fill(DeviceInk.mix(x.energy, p.core, 0.3).withValues(alpha: x.lit)),
      );
      x.glow(const Offset(0.86, -0.06), 0.36, x.energy, x.lit * sp);
    }
    final nacelle = DeviceInk.poly(const [
      Offset(-0.5, -0.66),
      Offset(0.5, -0.42),
      Offset(0.84, -0.26),
      Offset(0.84, 0.14),
      Offset(0.5, 0.3),
      Offset(-0.5, 0.54),
    ]);
    x.solid(nacelle, x.shell, light: 0.35);
    x.c.drawLine(
      const Offset(0.5, -0.42),
      const Offset(0.5, 0.3),
      x.line(DeviceInk.mix(x.shell, x.ink, 0.4), 0.04),
    );
    const c0 = Offset(-0.5, -0.06);
    x.solid(
      Path()..addOval(Rect.fromCenter(center: c0, width: 0.56, height: 1.22)),
      x.graphite,
    );
    final disc = Rect.fromCenter(center: c0, width: 0.42, height: 1.0);
    x.c.drawOval(
      disc,
      Paint()
        ..shader = Gradient.radial(c0, 0.5, [
          DeviceInk.mix(p.casing, p.core, 0.8 * x.lit),
          DeviceInk.mix(p.casing, x.energy, 0.7 * x.lit),
        ]),
    );
    x.c
      ..save()
      ..translate(c0.dx, c0.dy)
      ..scale(0.42, 1)
      ..rotate(SigDeviceExpansionA.angle(x, 0.2, 20, 0.5));
    final blade = x.line(
      DeviceInk.mix(x.graphite, x.shell, 0.5).withValues(alpha: 1 - 0.6 * sp),
      0.09,
    );
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final d = Offset(math.cos(a), math.sin(a));
      x.c.drawLine(d * 0.12, d * 0.46 + Offset(-d.dy, d.dx) * 0.1, blade);
    }
    x.c.restore();
    x.c
      ..drawOval(disc, x.line(x.ink, DeviceInk.inkWidth))
      ..drawOval(
        Rect.fromCenter(center: c0, width: 0.12, height: 0.24),
        x.fill(x.shell),
      );
    x.led(const Offset(0.3, 0.14), 0.055);
    x.streak(const Offset(-0.2, -0.54), const Offset(0.4, -0.4), alpha: 0.5);
  }

  /// Star shuttle: a compact upright shuttle held by a gantry on a launch
  /// pad. Off: dark windows and nozzle. On: the engine rumbles to life
  /// with a flickering plume, the band lights and wingtip lights blink.
  static void starShuttle(DeviceInk x) {
    final p = x.p;
    final since = x.s.since;
    final boot = _ramp(x, 0.5) * x.lit;
    final rumble = since != null && since < 0.6
        ? math.sin(since * 80) * 0.02
        : 0.0;
    x.solid(DeviceInk.rr(-0.8, 0.68, 1.6, 0.18, 0.06), x.graphite);
    x.solid(DeviceInk.rr(0.56, -0.46, 0.16, 1.16, 0.05), x.graphite);
    for (final y in const [-0.24, 0.16]) {
      _rod(x, Offset(0.56, y), Offset(0.2, y), 0.06, x.graphite);
    }
    if (boot > 0) {
      final flick = 0.85 + 0.15 * math.sin(x.t * 37);
      final tip = 0.62 + 0.32 * boot * flick;
      x.glow(Offset(0, tip - 0.06), 0.4, x.energy, boot);
      x.c.drawPath(
        DeviceInk.poly([
          const Offset(-0.18, 0.58),
          const Offset(0.18, 0.58),
          Offset(0, tip),
        ]),
        Paint()
          ..shader = Gradient.linear(const Offset(0, 0.58), Offset(0, tip), [
            p.core.withValues(alpha: boot),
            x.energy.withValues(alpha: 0.5 * boot),
          ]),
      );
    }
    x.c
      ..save()
      ..translate(rumble, 0);
    final wing = DeviceInk.mix(x.shell, p.shellShade, 0.3);
    for (final sx in const [-1.0, 1.0]) {
      x.solid(
        DeviceInk.poly([
          Offset(sx * 0.16, -0.04),
          Offset(sx * 0.56, 0.48),
          Offset(sx * 0.16, 0.46),
        ]),
        wing,
      );
    }
    x.solid(
      DeviceInk.poly(const [
        Offset(-0.14, 0.46),
        Offset(0.14, 0.46),
        Offset(0.17, 0.6),
        Offset(-0.17, 0.6),
      ]),
      x.graphite,
    );
    final body = Path()
      ..moveTo(0, -0.9)
      ..quadraticBezierTo(0.24, -0.62, 0.22, -0.2)
      ..lineTo(0.2, 0.48)
      ..lineTo(-0.2, 0.48)
      ..lineTo(-0.22, -0.2)
      ..quadraticBezierTo(-0.24, -0.62, 0, -0.9)
      ..close();
    x.solid(body, x.shell, light: 0.35, shade: 0.2);
    x.c
      ..save()
      ..clipPath(body);
    x.c.drawRect(
      const Rect.fromLTRB(-0.3, -0.95, 0.3, -0.7),
      x.fill(x.graphite),
    );
    x.c.drawRect(
      const Rect.fromLTRB(-0.3, 0.02, 0.3, 0.08),
      x.fill(DeviceInk.mix(p.glassOff, x.energy, boot)),
    );
    x.c.restore();
    x.c.drawPath(body, x.line(x.ink, DeviceInk.inkWidth));
    SigDeviceExpansionA.pane(
      x,
      DeviceInk.rr(-0.1, -0.52, 0.2, 0.15, 0.06),
      0.5 * boot,
    );
    for (var i = 0; i < 2; i++) {
      final sx = i == 0 ? -0.54 : 0.54;
      final blink = x.on && (x.s.running * 2).floor() % 2 == i ? boot : 0.0;
      x.glow(Offset(sx, 0.47), 0.2, x.energy, blink);
      x.c.drawCircle(
        Offset(sx, 0.47),
        0.05,
        x.fill(DeviceInk.mix(p.glassOff, x.energy, blink)),
      );
    }
    x.streak(const Offset(-0.12, -0.3), const Offset(-0.13, 0.34), width: 0.05);
    x.c.restore();
  }

  /// A point on the infinity frame (lemniscate), [a] in radians.
  static Offset _lemniscate(double a) {
    final d = 1 + math.pow(math.sin(a), 2);
    return Offset(
      0.8 * math.cos(a) / d,
      -0.08 + 1.1 * math.sin(a) * math.cos(a) / d,
    );
  }

  /// Infinity core: a faceted crystal at the crossing of an infinity
  /// frame on a pedestal. Off: dark crystal, empty groove. On: an energy
  /// trace runs round the frame once, then three sparks loop it forever
  /// while the crystal glows.
  static void infinityCore(DeviceInk x) {
    final p = x.p;
    _rod(x, const Offset(0, 0.2), const Offset(0, 0.5), 0.1, x.graphite);
    x.solid(
      DeviceInk.poly(const [
        Offset(-0.3, 0.5),
        Offset(0.3, 0.5),
        Offset(0.46, 0.84),
        Offset(-0.46, 0.84),
      ]),
      x.graphite,
      light: 0.3,
    );
    final frame = Path();
    for (var i = 0; i <= 72; i++) {
      final o = _lemniscate(i * 2 * math.pi / 72);
      if (i == 0) {
        frame.moveTo(o.dx, o.dy);
      } else {
        frame.lineTo(o.dx, o.dy);
      }
    }
    x.c
      ..drawPath(frame, x.line(x.ink, 0.22))
      ..drawPath(
        frame,
        x.line(DeviceInk.mix(x.graphite, p.shellShade, 0.35), 0.15),
      )
      ..drawPath(frame, x.line(p.casing, 0.07));
    final trace = _ramp(x, 0.8);
    if (trace > 0) {
      for (final m in frame.computeMetrics()) {
        SigDeviceExpansionA.beam(
          x,
          m.extractPath(0, m.length * trace),
          x.lit,
          width: 0.1,
        );
      }
    }
    if (trace >= 1) {
      for (var i = 0; i < 3; i++) {
        final at = _lemniscate(x.s.running * 1.8 + i * 2 * math.pi / 3);
        x.glow(at, 0.2, x.energy, x.lit);
        x.c.drawCircle(at, 0.05, x.fill(p.core.withValues(alpha: x.lit)));
      }
    }
    const c0 = Offset(0, -0.08);
    x.glow(c0, 0.7, x.energy, x.lit * 0.8);
    final crystal = DeviceInk.poly(const [
      Offset(0, -0.56),
      Offset(0.18, -0.26),
      Offset(0.18, 0.1),
      Offset(0, 0.4),
      Offset(-0.18, 0.1),
      Offset(-0.18, -0.26),
    ]);
    x.c
      ..drawPath(
        crystal,
        Paint()
          ..shader = Gradient.linear(
            const Offset(0, -0.56),
            const Offset(0, 0.4),
            [
              DeviceInk.mix(
                SigDeviceExpansionA.glass(x, 0.2 * x.lit),
                p.core,
                0.25 + 0.6 * x.lit,
              ),
              SigDeviceExpansionA.glass(x, x.lit),
            ],
          ),
      )
      ..drawPath(crystal, x.line(x.ink, DeviceInk.inkWidth));
    final facet = x.line(p.core.withValues(alpha: 0.3 + 0.5 * x.lit), 0.025);
    x.c
      ..drawLine(const Offset(0, -0.56), const Offset(0, 0.4), facet)
      ..drawLine(const Offset(-0.18, -0.26), const Offset(0.18, 0.1), facet);
    x.led(const Offset(0, 0.68), 0.055);
  }
}
