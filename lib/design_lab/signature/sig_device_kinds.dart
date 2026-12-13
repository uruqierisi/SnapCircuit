import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/design_lab/signature/sig_device_art.dart';

/// Concept D devices, part 1 (Phase 5.4): the source and the first four
/// receivers. Each has its own silhouette and shows its function when
/// powered: the lamp lights, the robot wakes, the fan spins up, the
/// battery charges.
abstract final class SigDeviceKinds {
  static Float64List scaleMatrix(double k, [double dx = 0, double dy = 0]) =>
      Float64List.fromList([k, 0, 0, 0, 0, k, 0, 0, 0, 0, 1, 0, dx, dy, 0, 1]);

  /// Smooth spin-up: angle after [since] seconds for a top speed of
  /// [speed] rad/s reached with time constant [tau].
  static double spin(double since, double speed, double tau) =>
      speed * (since - tau * (1 - math.exp(-since / tau)));

  /// Power source: a hexagonal power terminal with a glowing bolt core and
  /// energy orbiting it. Always live.
  static void source(DeviceInk x) {
    final p = x.p;
    final pulse = 0.8 + 0.2 * math.sin(x.t * 3.6);
    x.glow(Offset.zero, 1.2, x.energy, 0.55 * pulse);
    final hex = DeviceInk.ngon(6, 0.95, a0: math.pi / 6);
    x.solid(hex, x.graphite, light: 0.3);
    final face = DeviceInk.ngon(6, 0.7, a0: math.pi / 6);
    x.c
      ..drawPath(face, x.fill(DeviceInk.mix(p.casing, x.energy, 0.18)))
      ..drawPath(face, x.line(x.energy.withValues(alpha: 0.9 * pulse), 0.06));
    final bolt = Glyphs.bolt().transform(scaleMatrix(0.95));
    x.glow(Offset.zero, 0.6, x.energy, pulse);
    x.c
      ..drawPath(bolt, x.fill(p.core))
      ..drawPath(bolt, x.line(x.energy, 0.05));
    // Two sparks orbit the core.
    for (var i = 0; i < 2; i++) {
      final a = x.t * 2.4 + i * math.pi;
      final at = Offset(math.cos(a) * 0.55, math.sin(a) * 0.55);
      x.c.drawCircle(at, 0.06, x.fill(p.core.withValues(alpha: 0.9)));
    }
    if (x.detail) {
      for (var i = 0; i < 6; i++) {
        final a = math.pi / 6 + i * math.pi / 3;
        x.screw(Offset(math.cos(a) * 0.82, math.sin(a) * 0.82), 0.05);
      }
    }
    x.streak(
      const Offset(-0.55, -0.62),
      const Offset(-0.2, -0.8),
      width: 0.06,
      alpha: 0.35,
    );
  }

  /// Lamp: a classic bulb on a screw base. Off: smoked glass and a dark
  /// filament. On: warm light, a white-hot filament and soft rays; it
  /// flickers once as it ignites.
  static void lamp(DeviceInk x) {
    final p = x.p;
    const bulb = Offset(0, -0.28);
    final warm = DeviceInk.mix(p.gold, p.core, 0.5);
    final since = x.s.since;
    final ignite = since != null && since < 0.28
        ? (0.55 + 0.45 * math.sin(since * 90).abs())
        : 1.0;
    final level = x.lit * ignite;
    x.glow(bulb, 1.3, warm, level);
    if (x.on) {
      for (var i = 0; i < 8; i++) {
        final a = -math.pi / 2 + i * math.pi / 4;
        final d = Offset(math.cos(a), math.sin(a));
        x.c.drawLine(
          bulb + d * 0.74,
          bulb + d * (0.88 + 0.05 * math.sin(x.t * 4 + i)),
          x.line(warm.withValues(alpha: level * 0.85), 0.06),
        );
      }
    }
    // Screw base and contact tip.
    final base = DeviceInk.rr(-0.3, 0.2, 0.6, 0.46, 0.08);
    x.solid(base, DeviceInk.mix(p.shellShade, p.shell, 0.35), light: 0.35);
    for (var i = 0; i < 3; i++) {
      final y = 0.3 + i * 0.12;
      x.c.drawLine(
        Offset(-0.28, y),
        Offset(0.28, y + 0.04),
        x.line(x.ink, 0.035),
      );
    }
    x.solid(DeviceInk.rr(-0.14, 0.64, 0.28, 0.16, 0.06), x.graphite);
    // Glass: globe and neck.
    final glass = Path.combine(
      PathOperation.union,
      DeviceInk.circle(bulb.dx, bulb.dy, 0.56),
      DeviceInk.poly(const [
        Offset(-0.3, 0.05),
        Offset(0.3, 0.05),
        Offset(0.26, 0.22),
        Offset(-0.26, 0.22),
      ]),
    );
    final b = glass.getBounds();
    final off = DeviceInk.mix(p.glassOff, p.core, 0.28);
    x.c
      ..drawPath(
        glass,
        Paint()
          ..shader = Gradient.radial(bulb, 0.62, [
            DeviceInk.mix(DeviceInk.mix(off, p.core, 0.25), p.core, level),
            DeviceInk.mix(off, warm, level),
          ]),
      )
      ..drawPath(glass, x.line(x.ink, DeviceInk.inkWidth));
    // Filament.
    final fil = Path()
      ..moveTo(-0.14, 0.12)
      ..lineTo(-0.14, -0.22)
      ..lineTo(-0.07, -0.34)
      ..lineTo(0, -0.22)
      ..lineTo(0.07, -0.34)
      ..lineTo(0.14, -0.22)
      ..lineTo(0.14, 0.12);
    x.c.drawPath(
      fil,
      x.line(
        DeviceInk.mix(DeviceInk.mix(p.shellShade, x.ink, 0.3), p.core, level),
        0.05,
      ),
    );
    x.streak(
      Offset(b.left + 0.18, b.top + 0.22),
      Offset(b.left + 0.12, b.top + 0.48),
      width: 0.07,
      alpha: 0.6,
    );
  }

  /// Mini robot: a compact head with a visor, antenna and ear bolts. It
  /// wakes on power: the eyes open and light, the antenna blinks.
  static void robot(DeviceInk x) {
    final p = x.p;
    final since = x.s.since;
    final open = !x.on
        ? 0.0
        : since == null
        ? 1.0
        : (since / 0.3).clamp(0.0, 1.0);
    final blink = x.on && (x.s.running % 3.2) > 3.05 ? 0.15 : 1.0;
    // Antenna.
    x.c.drawLine(
      const Offset(0, -0.5),
      const Offset(0, -0.8),
      x.line(x.ink, 0.07),
    );
    const tip = Offset(0, -0.86);
    final beacon = x.on ? 0.5 + 0.5 * math.sin(x.t * 5) : 0.0;
    x.glow(tip, 0.3, x.energy, beacon * x.lit);
    x.c
      ..drawCircle(
        tip,
        0.11,
        x.fill(DeviceInk.mix(p.glassOff, x.energy, beacon * x.lit)),
      )
      ..drawCircle(tip, 0.11, x.line(x.ink, DeviceInk.inkWidth * 0.8));
    // Ears.
    for (final sx in const [-1.0, 1.0]) {
      x.solid(
        DeviceInk.rr(sx * 0.86 - 0.1, -0.12, 0.2, 0.36, 0.06),
        x.graphite,
      );
    }
    // Head.
    final head = DeviceInk.rr(-0.76, -0.52, 1.52, 1.18, 0.3);
    x.solid(head, x.shell, light: 0.35, shade: 0.2);
    // Visor.
    final visor = DeviceInk.rr(-0.56, -0.26, 1.12, 0.5, 0.2);
    x.c
      ..drawPath(visor, x.fill(DeviceInk.mix(p.casing, x.energy, 0.12 * x.lit)))
      ..drawPath(visor, x.line(x.ink, DeviceInk.inkWidth));
    for (final sx in const [-0.25, 0.25]) {
      final at = Offset(sx, -0.01);
      if (open <= 0) {
        x.c.drawLine(
          at + const Offset(-0.1, 0),
          at + const Offset(0.1, 0),
          x.line(DeviceInk.mix(p.glassOff, p.core, 0.25), 0.05),
        );
        continue;
      }
      final h = 0.24 * open * blink;
      x.glow(at, 0.32, x.energy, x.lit);
      x.c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: at, width: 0.2, height: math.max(0.04, h)),
          const Radius.circular(0.08),
        ),
        x.fill(DeviceInk.mix(x.energy, p.core, 0.45)),
      );
    }
    // Mouth grille and cheek detail.
    for (var i = 0; i < 3; i++) {
      final cx = -0.16 + i * 0.16;
      x.c.drawLine(
        Offset(cx, 0.38),
        Offset(cx, 0.5),
        x.line(DeviceInk.mix(x.shell, x.ink, 0.45), 0.05),
      );
    }
    x.screw(const Offset(-0.6, 0.48), 0.045);
    x.screw(const Offset(0.6, 0.48), 0.045);
    x.streak(
      const Offset(-0.58, -0.38),
      const Offset(-0.2, -0.44),
      width: 0.06,
      alpha: 0.55,
    );
  }

  /// Cooling fan: a square housing with a round intake and three blades
  /// that spin up smoothly when powered and coast still when off.
  static void fan(DeviceInk x) {
    final p = x.p;
    final housing = DeviceInk.rr(-0.88, -0.88, 1.76, 1.76, 0.28);
    x.solid(housing, x.graphite, light: 0.28);
    for (final (sx, sy) in const [
      (-1.0, -1.0),
      (1.0, -1.0),
      (-1.0, 1.0),
      (1.0, 1.0),
    ]) {
      x.c.drawCircle(
        Offset(sx * 0.62, sy * 0.62),
        0.07,
        x.fill(DeviceInk.mix(x.graphite, p.core, 0.25)),
      );
    }
    final intake = DeviceInk.circle(0, 0, 0.7);
    x.c
      ..drawPath(intake, x.fill(p.casing))
      ..drawPath(intake, x.line(DeviceInk.mix(x.graphite, p.core, 0.3), 0.05));
    final since = x.s.since;
    final angle = !x.on
        ? 0.5
        : 0.5 + spin(since ?? x.s.running, 14 * x.lit, 0.45);
    final speed = !x.on ? 0.0 : (1 - math.exp(-(since ?? 9) / 0.45)) * x.lit;
    if (speed > 0.5) {
      x.c.drawCircle(
        Offset.zero,
        0.62,
        x.fill(x.shell.withValues(alpha: 0.18 * speed)),
      );
    }
    x.c
      ..save()
      ..rotate(angle);
    for (var i = 0; i < 3; i++) {
      x.c
        ..save()
        ..rotate(i * 2 * math.pi / 3);
      final blade = Path()
        ..moveTo(0.06, -0.08)
        ..quadraticBezierTo(0.62, -0.42, 0.6, 0.02)
        ..quadraticBezierTo(0.36, 0.1, 0.06, 0.08)
        ..close();
      x.c
        ..drawPath(blade, x.fill(x.shell.withValues(alpha: 1 - 0.45 * speed)))
        ..drawPath(blade, x.line(x.ink, DeviceInk.inkWidth * 0.7));
      x.c.restore();
    }
    x.c.restore();
    x.c
      ..drawCircle(Offset.zero, 0.16, x.fill(x.shell))
      ..drawCircle(Offset.zero, 0.16, x.line(x.ink, DeviceInk.inkWidth));
    x.led(const Offset(0, 0), 0.07);
  }

  /// Energy battery: an upright cell whose four level bars charge one by
  /// one when powered. Off, a single red bar shows it is empty.
  static void battery(DeviceInk x) {
    final p = x.p;
    x.solid(
      DeviceInk.rr(-0.2, -0.92, 0.4, 0.18, 0.05),
      DeviceInk.mix(p.shellShade, p.shell, 0.4),
    );
    final body = DeviceInk.rr(-0.52, -0.78, 1.04, 1.66, 0.18);
    x.solid(body, x.graphite, light: 0.25);
    const well = Rect.fromLTRB(-0.36, -0.62, 0.36, 0.72);
    x.c.drawRRect(
      RRect.fromRectAndRadius(well, const Radius.circular(0.08)),
      x.fill(p.casing),
    );
    final since = x.s.since;
    final charge = !x.on
        ? 0.0
        : since == null
        ? 1.0
        : (since / 0.8).clamp(0.0, 1.0);
    const bars = 4;
    final h = (well.height - 0.1) / bars;
    for (var i = 0; i < bars; i++) {
      final top = well.bottom - 0.05 - (i + 1) * h;
      final r = Rect.fromLTRB(
        well.left + 0.06,
        top + 0.03,
        well.right - 0.06,
        top + h - 0.03,
      );
      final filled = charge * bars - i;
      final colour = !x.on
          ? (i == 0 ? p.danger : DeviceInk.mix(p.glassOff, p.casing, 0.3))
          : DeviceInk.mix(
              DeviceInk.mix(p.glassOff, p.casing, 0.3),
              x.energy,
              filled.clamp(0.0, 1.0) * x.lit,
            );
      x.c.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(0.04)),
        x.fill(colour),
      );
    }
    if (x.on && charge >= 1) {
      final bolt = Glyphs.bolt().transform(scaleMatrix(0.42, 0, 0.05));
      x.c.drawPath(bolt, x.fill(p.core.withValues(alpha: 0.9 * x.lit)));
    }
    x.streak(
      const Offset(-0.4, -0.66),
      const Offset(-0.4, 0.2),
      width: 0.06,
      alpha: 0.3,
    );
  }
}
