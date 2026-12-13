import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/design_lab/signature/sig_device_art.dart';
import 'package:snap_circuit/design_lab/signature/sig_device_kinds.dart';

/// Concept D devices, part 2 (Phase 5.4): the later collection devices.
abstract final class SigDeviceKindsMore {
  /// Neon lamp: a bent glass tube on a mounting plate. It strikes with a
  /// short flicker, then glows steadily.
  static void neonLamp(DeviceInk x) {
    final p = x.p;
    final plate = DeviceInk.rr(-0.9, 0.36, 1.8, 0.42, 0.12);
    x.solid(plate, x.graphite, light: 0.25);
    x.screw(const Offset(-0.7, 0.57), 0.05);
    x.screw(const Offset(0.7, 0.57), 0.05);
    final tube = Path()
      ..moveTo(-0.66, 0.36)
      ..lineTo(-0.66, -0.36)
      ..quadraticBezierTo(-0.66, -0.72, -0.33, -0.72)
      ..quadraticBezierTo(0, -0.72, 0, -0.36)
      ..lineTo(0, 0.0)
      ..quadraticBezierTo(0, 0.3, 0.33, 0.3)
      ..quadraticBezierTo(0.66, 0.3, 0.66, -0.05)
      ..lineTo(0.66, -0.68);
    final since = x.s.since;
    final strike = since != null && since < 0.4
        ? ((since * 30).floor().isEven ? 1.0 : 0.35)
        : 1.0;
    final level = x.lit * strike;
    final neon = DeviceInk.mix(x.energy, p.core, 0.15);
    if (level > 0) {
      x.c.drawPath(tube, x.line(neon.withValues(alpha: 0.35 * level), 0.5));
    }
    x.c
      ..drawPath(tube, x.line(x.ink, 0.27))
      ..drawPath(
        tube,
        x.line(
          DeviceInk.mix(DeviceInk.mix(p.glassOff, p.core, 0.35), neon, level),
          0.17,
        ),
      );
    if (level > 0) {
      x.c.drawPath(tube, x.line(p.core.withValues(alpha: 0.9 * level), 0.06));
    }
    // Electrode caps where the tube meets the plate.
    for (final at in const [Offset(-0.66, 0.36), Offset(0.66, 0.36)]) {
      x.solid(
        DeviceInk.rr(at.dx - 0.13, at.dy - 0.14, 0.26, 0.16, 0.04),
        DeviceInk.mix(p.shellShade, p.shell, 0.4),
      );
    }
  }

  /// Industrial fan: a heavy octagonal housing with a guard grille and
  /// five blades; it spins up slower than the cooling fan.
  static void industrialFan(DeviceInk x) {
    final p = x.p;
    final hazard = p.materials[1];
    final housing = DeviceInk.ngon(8, 0.96, a0: math.pi / 8);
    x.solid(housing, DeviceInk.mix(x.graphite, hazard, 0.18), light: 0.3);
    // Hazard bar on top.
    x.c
      ..save()
      ..clipPath(housing);
    x.c.drawRect(const Rect.fromLTRB(-1, -1, 1, -0.74), x.fill(hazard));
    for (var i = -4; i < 5; i++) {
      final dx = i * 0.24;
      x.c.drawLine(
        Offset(dx, -0.74),
        Offset(dx + 0.16, -1),
        x.line(x.ink, 0.07),
      );
    }
    x.c.restore();
    final intake = DeviceInk.circle(0, 0.06, 0.66);
    x.c.drawPath(intake, x.fill(p.casing));
    final since = x.s.since;
    final angle = !x.on
        ? 0.2
        : 0.2 + SigDeviceKinds.spin(since ?? x.s.running, 11 * x.lit, 0.8);
    x.c
      ..save()
      ..translate(0, 0.06)
      ..rotate(angle);
    for (var i = 0; i < 5; i++) {
      x.c
        ..save()
        ..rotate(i * 2 * math.pi / 5);
      final blade = Path()
        ..moveTo(0.05, -0.06)
        ..quadraticBezierTo(0.5, -0.3, 0.58, 0.04)
        ..lineTo(0.08, 0.07)
        ..close();
      x.c
        ..drawPath(blade, x.fill(DeviceInk.mix(x.shell, p.shellShade, 0.3)))
        ..drawPath(blade, x.line(x.ink, DeviceInk.inkWidth * 0.6));
      x.c.restore();
    }
    x.c.restore();
    // Guard grille.
    final grille = x.line(DeviceInk.mix(x.graphite, p.core, 0.35), 0.04);
    x.c
      ..drawCircle(const Offset(0, 0.06), 0.66, grille)
      ..drawCircle(const Offset(0, 0.06), 0.42, grille)
      ..drawLine(const Offset(-0.66, 0.06), const Offset(0.66, 0.06), grille)
      ..drawLine(const Offset(0, -0.6), const Offset(0, 0.72), grille)
      ..drawCircle(const Offset(0, 0.06), 0.13, x.fill(x.shell))
      ..drawCircle(
        const Offset(0, 0.06),
        0.13,
        x.line(x.ink, DeviceInk.inkWidth),
      );
    x.led(const Offset(0.66, 0.66), 0.08);
  }

  /// Power cell: a tall hexagonal capsule with metal caps and a crystal
  /// window whose core pulses with stored energy.
  static void powerCell(DeviceInk x) {
    final p = x.p;
    final body = DeviceInk.poly(const [
      Offset(0, -0.94),
      Offset(0.56, -0.62),
      Offset(0.56, 0.62),
      Offset(0, 0.94),
      Offset(-0.56, 0.62),
      Offset(-0.56, -0.62),
    ]);
    x.solid(body, DeviceInk.mix(p.shellShade, p.shell, 0.35), light: 0.35);
    final window = DeviceInk.poly(const [
      Offset(0, -0.6),
      Offset(0.34, -0.4),
      Offset(0.34, 0.4),
      Offset(0, 0.6),
      Offset(-0.34, 0.4),
      Offset(-0.34, -0.4),
    ]);
    final beat = x.on ? 0.75 + 0.25 * math.sin(x.t * 3) : 0.0;
    x.c
      ..drawPath(
        window,
        Paint()
          ..shader = Gradient.radial(Offset.zero, 0.6, [
            DeviceInk.mix(p.casing, p.core, beat * x.lit * 0.9),
            DeviceInk.mix(p.casing, x.energy, x.lit),
          ]),
      )
      ..drawPath(window, x.line(x.ink, DeviceInk.inkWidth));
    // Facets of the crystal.
    final facet = x.line(
      DeviceInk.mix(
        p.glassOff,
        p.core,
        0.25 + 0.6 * x.lit,
      ).withValues(alpha: 0.7),
      0.03,
    );
    x.c
      ..drawLine(const Offset(0, -0.6), const Offset(0, 0.6), facet)
      ..drawLine(const Offset(-0.34, -0.4), const Offset(0.34, 0.4), facet)
      ..drawLine(const Offset(0.34, -0.4), const Offset(-0.34, 0.4), facet);
    x.glow(Offset.zero, 0.7, x.energy, x.lit * beat);
    for (final y in const [-0.78, 0.78]) {
      x.c.drawLine(Offset(-0.3, y), Offset(0.3, y), x.line(x.ink, 0.05));
    }
    x.streak(
      const Offset(-0.44, -0.5),
      const Offset(-0.44, 0.3),
      width: 0.05,
      alpha: 0.5,
    );
  }

  /// Advanced robot: an angular head with a scanning visor and twin
  /// antennae. On power the scanner sweeps across the visor.
  static void advancedRobot(DeviceInk x) {
    final p = x.p;
    for (final sx in const [-0.42, 0.42]) {
      x.c.drawLine(
        Offset(sx, -0.5),
        Offset(sx * 1.3, -0.86),
        x.line(x.ink, 0.06),
      );
      x.c.drawCircle(
        Offset(sx * 1.3, -0.88),
        0.07,
        x.fill(x.on ? x.energy : DeviceInk.mix(p.glassOff, x.ink, 0.2)),
      );
    }
    final head = DeviceInk.poly(const [
      Offset(-0.66, -0.56),
      Offset(0.66, -0.56),
      Offset(0.88, -0.1),
      Offset(0.7, 0.7),
      Offset(-0.7, 0.7),
      Offset(-0.88, -0.1),
    ]);
    x.solid(head, DeviceInk.mix(x.graphite, p.materials[2], 0.25), light: 0.3);
    final visor = DeviceInk.rr(-0.66, -0.3, 1.32, 0.38, 0.14);
    x.c
      ..drawPath(visor, x.fill(p.casing))
      ..drawPath(visor, x.line(x.ink, DeviceInk.inkWidth));
    if (x.on) {
      final since = x.s.since;
      final boot = since == null ? 1.0 : (since / 0.4).clamp(0.0, 1.0);
      final sweep = math.sin(x.t * 2.6) * 0.5 * boot;
      x.c
        ..save()
        ..clipPath(visor);
      x.c.drawRect(
        Rect.fromCenter(center: Offset(sweep, -0.11), width: 0.4, height: 0.38),
        Paint()
          ..shader = Gradient.linear(
            Offset(sweep - 0.2, 0),
            Offset(sweep + 0.2, 0),
            [
              x.energy.withValues(alpha: 0),
              DeviceInk.mix(x.energy, p.core, 0.5).withValues(alpha: x.lit),
              x.energy.withValues(alpha: 0),
            ],
            [0, 0.5, 1],
          ),
      );
      x.c.drawLine(
        const Offset(-0.6, -0.11),
        const Offset(0.6, -0.11),
        x.line(x.energy.withValues(alpha: 0.55 * x.lit * boot), 0.04),
      );
      x.c.restore();
    }
    // Jaw vents.
    for (var i = 0; i < 4; i++) {
      final cx = -0.27 + i * 0.18;
      x.c.drawLine(
        Offset(cx, 0.32),
        Offset(cx, 0.52),
        x.line(DeviceInk.mix(x.graphite, p.core, 0.35), 0.05),
      );
    }
    x.led(const Offset(0.6, 0.48), 0.06);
    x.streak(
      const Offset(-0.5, -0.46),
      const Offset(-0.1, -0.46),
      width: 0.05,
      alpha: 0.4,
    );
  }

  /// Energy generator: a turbine drum with copper coils and two terminal
  /// posts; powered, the coils glow and arcs jump between the posts.
  static void generator(DeviceInk x) {
    final p = x.p;
    final copper = p.materials[4];
    final drum = DeviceInk.rr(-0.78, -0.42, 1.56, 1.2, 0.26);
    x.solid(drum, x.graphite, light: 0.28);
    final beat = x.on ? 0.65 + 0.35 * math.sin(x.t * 7) : 0.0;
    for (var i = 0; i < 3; i++) {
      final y = -0.22 + i * 0.32;
      final coil = DeviceInk.rr(-0.7, y, 1.4, 0.18, 0.08);
      x.c
        ..drawPath(
          coil,
          x.fill(DeviceInk.mix(copper, x.energy, 0.55 * x.lit * beat)),
        )
        ..drawPath(coil, x.line(x.ink, DeviceInk.inkWidth * 0.7));
    }
    // Terminal posts.
    for (final sx in const [-0.42, 0.42]) {
      x.solid(
        DeviceInk.rr(sx - 0.1, -0.74, 0.2, 0.34, 0.05),
        DeviceInk.mix(p.shellShade, p.shell, 0.45),
      );
      x.c.drawCircle(
        Offset(sx, -0.78),
        0.1,
        x.fill(x.on ? DeviceInk.mix(x.energy, p.core, 0.4) : p.glassOff),
      );
    }
    if (x.on) {
      final seed = (x.t * 14).floor();
      final arc = Path()..moveTo(-0.42, -0.8);
      for (var i = 1; i < 6; i++) {
        final k = i / 6;
        final jitter = math.sin(seed * 12.9898 + i * 78.233) * 0.12;
        arc.lineTo(-0.42 + 0.84 * k, -0.86 + jitter);
      }
      arc.lineTo(0.42, -0.8);
      x.glow(const Offset(0, -0.84), 0.6, x.energy, x.lit * 0.8);
      x.c
        ..drawPath(arc, x.line(x.energy.withValues(alpha: x.lit), 0.08))
        ..drawPath(arc, x.line(p.core.withValues(alpha: x.lit), 0.03));
    }
    x.screw(const Offset(-0.62, 0.66), 0.05);
    x.screw(const Offset(0.62, 0.66), 0.05);
  }

  /// Circuit core: a processor package with pins on every side; powered,
  /// its nine cores light in a travelling wave.
  static void circuitCore(DeviceInk x) {
    final p = x.p;
    final pin = x.line(DeviceInk.mix(p.shellShade, p.shell, 0.4), 0.1);
    for (var i = 0; i < 5; i++) {
      final k = -0.48 + i * 0.24;
      x.c
        ..drawLine(Offset(k, -0.92), Offset(k, -0.7), pin)
        ..drawLine(Offset(k, 0.7), Offset(k, 0.92), pin)
        ..drawLine(Offset(-0.92, k), Offset(-0.7, k), pin)
        ..drawLine(Offset(0.7, k), Offset(0.92, k), pin);
    }
    final pkg = DeviceInk.rr(-0.72, -0.72, 1.44, 1.44, 0.16);
    x.solid(pkg, x.graphite, light: 0.25);
    final die = Rect.fromCenter(center: Offset.zero, width: 0.96, height: 0.96);
    x.c.drawRRect(
      RRect.fromRectAndRadius(die, const Radius.circular(0.08)),
      x.fill(p.casing),
    );
    final cell = die.width / 3;
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 3; c++) {
        final rect = Rect.fromLTWH(
          die.left + c * cell + 0.05,
          die.top + r * cell + 0.05,
          cell - 0.1,
          cell - 0.1,
        );
        final wave = x.on
            ? 0.55 + 0.45 * math.sin(x.t * 4 - (r + c) * 0.9)
            : 0.0;
        final centre = r == 1 && c == 1;
        final colour = DeviceInk.mix(
          DeviceInk.mix(p.glassOff, p.casing, 0.35),
          centre ? p.core : x.energy,
          x.lit * (centre ? 1 : wave),
        );
        x.c.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(0.04)),
          x.fill(colour),
        );
      }
    }
    x.glow(Offset.zero, 0.5, x.energy, x.lit * 0.6);
    x.c.drawCircle(
      const Offset(-0.56, -0.56),
      0.05,
      x.fill(DeviceInk.mix(x.graphite, p.core, 0.5)),
    );
  }
}
