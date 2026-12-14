import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/board/sig_device_kinds.dart';

/// Phase 17 expansion devices, part 1 (D-072), plus the small drawing
/// vocabulary the four expansion files share. Same Concept D materials as
/// the original ten: ceramic shell, graphite, ink outline, gradient
/// shading, channel-coloured energy, no blur.
abstract final class SigDeviceExpansionA {
  /// Activation progress 0…1 over [dur] seconds (1 when shown running).
  static double ramp(DeviceInk x, double dur) {
    if (!x.on) return 0;
    final since = x.s.since;
    return since == null ? 1 : (since / dur).clamp(0.0, 1.0);
  }

  /// Smoothstep easing.
  static double ease(double k) => k * k * (3 - 2 * k);

  /// Spin-up speed fraction 0…1 for time constant [tau].
  static double speed(DeviceInk x, double tau) =>
      x.on ? (1 - math.exp(-(x.s.since ?? 9) / tau)) * x.lit : 0;

  /// Rotor angle: parked at [rest] when off, spinning up to [top] rad/s.
  static double angle(DeviceInk x, double rest, double top, double tau) => x.on
      ? rest + SigDeviceKinds.spin(x.s.since ?? x.s.running, top * x.lit, tau)
      : rest;

  /// Deterministic pseudo-random 0…1 for frame [seed] and item [i].
  static double hash(int seed, int i) =>
      (math.sin(seed * 12.9898 + i * 78.233) * 43758.5453) % 1;

  /// Dark glass when off, energy-tinted at [level].
  static Color glass(DeviceInk x, double level) => DeviceInk.mix(
    DeviceInk.mix(x.p.glassOff, x.p.casing, 0.25),
    x.energy,
    level.clamp(0.0, 1.0),
  );

  /// A glass or screen surface with the ink outline.
  static void pane(DeviceInk x, Path path, double level) => x.c
    ..drawPath(path, x.fill(glass(x, level)))
    ..drawPath(path, x.line(x.ink, DeviceInk.inkWidth));

  /// A thick inked bar from [a] to [b] (struts, arms, legs).
  static void rod(DeviceInk x, Offset a, Offset b, double w, Color colour) =>
      x.c
        ..drawLine(a, b, x.line(x.ink, w + DeviceInk.inkWidth * 2))
        ..drawLine(a, b, x.line(colour, w));

  /// Jagged electric arc from [a] to [b], re-rolled by [seed].
  static Path zap(Offset a, Offset b, int seed, double amp, {int segs = 5}) {
    final d = b - a;
    final n = Offset(-d.dy, d.dx) / math.max(d.distance, 0.001);
    final path = Path()..moveTo(a.dx, a.dy);
    for (var i = 1; i < segs; i++) {
      final o = a + d * (i / segs) + n * ((hash(seed, i) - 0.5) * 2 * amp);
      path.lineTo(o.dx, o.dy);
    }
    return path..lineTo(b.dx, b.dy);
  }

  /// Glowing energy stroke: channel-coloured body, white-hot core.
  static void beam(DeviceInk x, Path path, double k, {double width = 0.08}) {
    if (k <= 0) return;
    x.c
      ..drawPath(path, x.line(x.energy.withValues(alpha: k.clamp(0, 1)), width))
      ..drawPath(
        path,
        x.line(x.p.core.withValues(alpha: k.clamp(0, 1)), width * 0.4),
      );
  }

  /// Charging station: an upright pillar with a screen and a holstered
  /// plug on a coiled cable. Off: dark screen. On: the cable lights and
  /// three charge bars fill bottom-up, then the full screen glows.
  static void chargingStation(DeviceInk x) {
    final charge = ramp(x, 0.9);
    x.solid(DeviceInk.rr(-0.78, 0.62, 1.24, 0.22, 0.08), x.graphite);
    final cable = Path()
      ..moveTo(0.6, -0.04)
      ..cubicTo(0.64, 0.46, 0.9, 0.6, 0.3, 0.5);
    x.c
      ..drawPath(cable, x.line(x.ink, 0.15))
      ..drawPath(
        cable,
        x.line(DeviceInk.mix(x.graphite, x.energy, x.lit * 0.85), 0.08),
      );
    x.solid(DeviceInk.rr(-0.62, -0.86, 0.96, 1.52, 0.22), x.shell, light: 0.3);
    final screen = DeviceInk.rr(-0.46, -0.68, 0.64, 0.7, 0.1);
    pane(x, screen, 0.12 * x.lit);
    for (var i = 0; i < 3; i++) {
      final fill = (charge * 3 - i).clamp(0.0, 1.0) * x.lit;
      final r = DeviceInk.rr(-0.36, -0.2 - i * 0.2, 0.44, 0.14, 0.04);
      x.c.drawPath(
        r,
        x.fill(DeviceInk.mix(glass(x, 0.08 * x.lit), x.energy, fill)),
      );
    }
    if (charge >= 1) {
      x.glow(const Offset(-0.14, -0.33), 0.5, x.energy, x.lit * 0.6);
    }
    // Holstered plug with its prongs up.
    for (final dx in const [-0.06, 0.06]) {
      x.c.drawLine(
        Offset(0.6 + dx, -0.36),
        Offset(0.6 + dx, -0.48),
        x.line(x.ink, 0.06),
      );
    }
    x.solid(DeviceInk.rr(0.46, -0.38, 0.28, 0.36, 0.08), x.graphite);
    x.c.drawLine(
      const Offset(0.34, -0.2),
      const Offset(0.46, -0.2),
      x.line(x.ink, 0.08),
    );
    x.led(const Offset(-0.14, 0.32), 0.07);
    x.screw(const Offset(-0.46, 0.52), 0.045);
    x.screw(const Offset(0.18, 0.52), 0.045);
    x.streak(const Offset(-0.5, -0.74), const Offset(-0.5, 0.2), alpha: 0.4);
  }

  /// Electric motor: a finned graphite frame with a copper winding band
  /// and a front rotor disc. Off: parked spokes, dull copper. On: the
  /// winding glows and the rotor spins up with a speed ring.
  static void electricMotor(DeviceInk x) {
    final p = x.p;
    x.solid(
      DeviceInk.poly(const [
        Offset(-0.7, 0.84),
        Offset(0.36, 0.84),
        Offset(0.22, 0.42),
        Offset(-0.56, 0.42),
      ]),
      x.graphite,
    );
    x.solid(
      DeviceInk.rr(-0.56, -0.74, 0.46, 0.28, 0.06),
      DeviceInk.mix(p.shellShade, p.shell, 0.4),
    );
    x.solid(DeviceInk.rr(-0.88, -0.52, 1.2, 1.02, 0.22), x.graphite);
    for (var i = 0; i < 4; i++) {
      final fx = -0.74 + i * 0.14;
      x.c.drawLine(
        Offset(fx, -0.4),
        Offset(fx, 0.38),
        x.line(DeviceInk.mix(x.graphite, p.core, 0.3), 0.05),
      );
    }
    final band = DeviceInk.rr(-0.18, -0.52, 0.16, 1.02, 0.04);
    x.c
      ..drawPath(
        band,
        x.fill(DeviceInk.mix(p.materials[4], x.energy, 0.65 * x.lit)),
      )
      ..drawPath(band, x.line(x.ink, DeviceInk.inkWidth * 0.8));
    const hub = Offset(0.38, -0.02);
    final sp = speed(x, 0.35);
    x.solid(DeviceInk.circle(hub.dx, hub.dy, 0.5), x.shell, light: 0.3);
    x.c.drawCircle(hub, 0.37, x.fill(p.casing));
    if (sp > 0.4) {
      x.c.drawCircle(
        hub,
        0.3,
        x.line(x.energy.withValues(alpha: 0.45 * sp), 0.05),
      );
    }
    x.c
      ..save()
      ..translate(hub.dx, hub.dy)
      ..rotate(angle(x, 0.4, 18, 0.35));
    final spoke = DeviceInk.mix(p.shellShade, x.shell, 0.5);
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2;
      final d = Offset(math.cos(a), math.sin(a));
      rod(x, d * 0.1, d * 0.3, 0.09, spoke.withValues(alpha: 1 - 0.5 * sp));
    }
    x.c.restore();
    x.solid(DeviceInk.circle(hub.dx, hub.dy, 0.11), spoke);
    x.led(const Offset(-0.33, -0.6), 0.065);
    x.screw(const Offset(-0.5, 0.64), 0.045);
    x.streak(const Offset(-0.76, -0.4), const Offset(-0.3, -0.4), alpha: 0.3);
  }

  /// Helper drone: a round body on skids with four rotors and two eyes.
  /// Off: it sits on its skids, rotors parked, eyes shut. On: the rotors
  /// blur, it lifts off and bobs, and the eyes light.
  static void helperDrone(DeviceInk x) {
    final p = x.p;
    final lift = ease(ramp(x, 0.6)) * x.lit;
    final bob = 0.04 * math.sin(x.s.running * 3) * lift;
    final sp = speed(x, 0.25);
    final a = angle(x, 0.7, 34, 0.25);
    if (lift > 0) {
      x.c.drawOval(
        Rect.fromCenter(center: const Offset(0, 0.82), width: 1.1, height: 0.1),
        x.fill(x.energy.withValues(alpha: 0.25 * lift)),
      );
    }
    x.c
      ..save()
      ..translate(0, -0.18 * lift + bob);
    final dark = x.graphite;
    // Back rotor pair, then skids and the front arms.
    for (final sx in const [-1.0, 1.0]) {
      rod(x, Offset(sx * 0.2, -0.2), Offset(sx * 0.42, -0.48), 0.07, dark);
      _rotor(x, Offset(sx * 0.42, -0.54), 0.22, a + sx, sp);
    }
    for (final sx in const [-1.0, 1.0]) {
      rod(x, Offset(sx * 0.22, 0.2), Offset(sx * 0.32, 0.58), 0.06, dark);
      rod(x, Offset(sx * 0.3, -0.04), Offset(sx * 0.68, -0.32), 0.1, dark);
    }
    rod(x, const Offset(-0.52, 0.6), const Offset(0.52, 0.6), 0.08, dark);
    x.solid(
      DeviceInk.rr(-0.44, -0.3, 0.88, 0.58, 0.24),
      x.shell,
      light: 0.35,
      shade: 0.2,
    );
    final visor = DeviceInk.rr(-0.3, -0.16, 0.6, 0.28, 0.14);
    pane(x, visor, 0.1 * x.lit);
    for (final sx in const [-0.12, 0.12]) {
      final at = Offset(sx, -0.02);
      if (!x.on) {
        x.c.drawLine(
          at + const Offset(-0.05, 0),
          at + const Offset(0.05, 0),
          x.line(DeviceInk.mix(p.glassOff, p.core, 0.25), 0.04),
        );
        continue;
      }
      x.glow(at, 0.2, x.energy, x.lit);
      x.c.drawCircle(at, 0.06, x.fill(DeviceInk.mix(x.energy, p.core, 0.4)));
    }
    for (final sx in const [-1.0, 1.0]) {
      _rotor(x, Offset(sx * 0.68, -0.4), 0.3, a - sx * 0.6, sp);
    }
    x.led(const Offset(0, 0.2), 0.05);
    x.streak(const Offset(-0.3, -0.24), const Offset(0.0, -0.26), alpha: 0.5);
    x.c.restore();
  }

  /// One rotor seen edge-on: a foreshortened blade on a hub post, blurred
  /// into a translucent disc at speed.
  static void _rotor(DeviceInk x, Offset at, double r, double a, double sp) {
    x.c.drawLine(at, at + const Offset(0, 0.08), x.line(x.ink, 0.07));
    if (sp > 0.3) {
      x.c.drawOval(
        Rect.fromCenter(center: at, width: r * 2, height: 0.12),
        x.fill(DeviceInk.mix(x.shell, x.energy, 0.4).withValues(alpha: sp)),
      );
    }
    final w = Offset(r * math.cos(a), 0);
    x.c
      ..drawLine(at - w, at + w, x.line(x.ink, 0.11))
      ..drawLine(
        at - w,
        at + w,
        x.line(x.shell.withValues(alpha: 1 - 0.7 * sp), 0.05),
      )
      ..drawCircle(at, 0.05, x.fill(x.graphite));
  }

  /// Capacitor bank: three sleeved capacitor cans on a rail under a bus
  /// bar. Off: empty level windows. On: the cans charge left to right,
  /// each window filling, then the bus bar lights.
  static void capacitorBank(DeviceInk x) {
    final p = x.p;
    final charge = ramp(x, 1.2) * 3;
    x.solid(DeviceInk.rr(-0.9, 0.46, 1.8, 0.32, 0.08), x.graphite);
    final full = charge >= 3 ? x.lit : 0.0;
    final metal = DeviceInk.mix(p.shellShade, p.shell, 0.45);
    rod(
      x,
      const Offset(-0.7, -0.8),
      const Offset(0.7, -0.8),
      0.08,
      DeviceInk.mix(metal, x.energy, full),
    );
    final sleeve = DeviceInk.mix(p.materials[0], x.graphite, 0.35);
    for (var i = 0; i < 3; i++) {
      final k = (charge - i).clamp(0.0, 1.0) * x.lit;
      x.glow(Offset(-0.58 + i * 0.58, 0), 0.5, x.energy, k >= 1 ? 0.5 : 0);
    }
    for (var i = 0; i < 3; i++) {
      final cx = -0.58 + i * 0.58;
      final k = (charge - i).clamp(0.0, 1.0) * x.lit;
      rod(x, Offset(cx, -0.56), Offset(cx, -0.8), 0.06, metal);
      x.solid(DeviceInk.rr(cx - 0.24, -0.6, 0.48, 1.12, 0.12), sleeve);
      x.c.drawRect(
        Rect.fromLTRB(cx + 0.1, -0.5, cx + 0.16, 0.42),
        x.fill(x.shell.withValues(alpha: 0.7)),
      );
      final lid = Rect.fromCenter(
        center: Offset(cx, -0.58),
        width: 0.46,
        height: 0.14,
      );
      x.c
        ..drawOval(lid, x.fill(metal))
        ..drawOval(lid, x.line(x.ink, DeviceInk.inkWidth * 0.8));
      const top = -0.38;
      const bottom = 0.36;
      pane(x, DeviceInk.rr(cx - 0.14, top, 0.16, bottom - top, 0.05), 0);
      if (k > 0) {
        final h = (bottom - top - 0.06) * k;
        x.c.drawRRect(
          RRect.fromLTRBR(
            cx - 0.11,
            bottom - 0.03 - h,
            cx - 0.01,
            bottom - 0.03,
            const Radius.circular(0.03),
          ),
          x.fill(DeviceInk.mix(x.energy, p.core, 0.2)),
        );
      }
    }
    x.screw(const Offset(-0.8, 0.62), 0.045);
    x.screw(const Offset(0.8, 0.62), 0.045);
  }

  /// Holo sign: a framed panel over a projector base. Off: an empty dark
  /// glass panel. On: a light cone rises and a bolt-in-ring hologram
  /// scans in from the bottom, flickering, then hums steadily.
  static void holoSign(DeviceInk x) {
    final p = x.p;
    final since = x.s.since;
    final flicker = since != null && since < 0.6
        ? ((since * 24).floor() % 3 == 0 ? 0.25 : 1.0)
        : 0.88 + 0.12 * math.sin(x.t * 9);
    final level = x.lit * flicker;
    final reveal = ramp(x, 0.45);
    final frame = DeviceInk.mix(x.graphite, p.shellShade, 0.2);
    x.solid(DeviceInk.rr(-0.86, -0.86, 0.14, 1.4, 0.05), frame);
    x.solid(DeviceInk.rr(0.72, -0.86, 0.14, 1.4, 0.05), frame);
    x.solid(DeviceInk.rr(-0.86, -0.9, 1.72, 0.14, 0.06), frame);
    final panel = DeviceInk.rr(-0.72, -0.76, 1.44, 1.2, 0.04);
    x.c.drawPath(panel, x.fill(glass(x, 0.08 * level).withValues(alpha: 0.6)));
    if (level > 0) {
      x.c.drawPath(
        DeviceInk.poly(const [
          Offset(-0.34, 0.44),
          Offset(0.34, 0.44),
          Offset(0.62, -0.7),
          Offset(-0.62, -0.7),
        ]),
        Paint()
          ..shader = Gradient.linear(
            const Offset(0, 0.44),
            const Offset(0, -0.7),
            [
              x.energy.withValues(alpha: 0.4 * level),
              x.energy.withValues(alpha: 0),
            ],
          ),
      );
      x.c
        ..save()
        ..clipRect(Rect.fromLTRB(-0.72, 0.44 - reveal * 1.24, 0.72, 0.44));
      const at = Offset(0, -0.18);
      x.glow(at, 0.6, x.energy, level * 0.6);
      x.c.drawCircle(
        at,
        0.38,
        x.line(x.energy.withValues(alpha: 0.9 * level), 0.08),
      );
      final bolt = DeviceInk.bolt().transform(
        SigDeviceKinds.scaleMatrix(0.6, at.dx, at.dy),
      );
      x.c
        ..drawPath(bolt, x.fill(x.energy.withValues(alpha: 0.85 * level)))
        ..drawPath(bolt, x.line(p.core.withValues(alpha: level), 0.03));
      for (var y = -0.66; y < 0.4; y += 0.12) {
        x.c.drawLine(
          Offset(-0.7, y),
          Offset(0.7, y),
          x.line(p.core.withValues(alpha: 0.14 * level), 0.025),
        );
      }
      x.c.restore();
    }
    x.c.drawPath(panel, x.line(x.ink, DeviceInk.inkWidth * 0.6));
    x.solid(DeviceInk.rr(-0.84, 0.44, 1.68, 0.38, 0.12), x.graphite);
    x.c.drawRRect(
      RRect.fromLTRBR(-0.4, 0.5, 0.4, 0.58, const Radius.circular(0.04)),
      x.fill(DeviceInk.mix(p.glassOff, x.energy, level)),
    );
    x.led(const Offset(0.62, 0.66), 0.06);
    x.screw(const Offset(-0.66, 0.66), 0.045);
  }
}
