import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/board/sig_device_expansion_a.dart';

/// Phase 17 expansion devices, part 3 (D-072).
abstract final class SigDeviceExpansionC {
  static double _ramp(DeviceInk x, double d) => SigDeviceExpansionA.ramp(x, d);

  static void _rod(DeviceInk x, Offset a, Offset b, double w, Color c) =>
      SigDeviceExpansionA.rod(x, a, b, w, c);

  /// Quantum computer: a dark cabinet holding a gilded three-tier
  /// cryostat "chandelier". Off: dull gold, dark qubits. On: the gold
  /// brightens, tiers wake top to bottom and the qubits blink in a
  /// shifting pattern while the cold tip glows.
  static void quantumComputer(DeviceInk x) {
    final p = x.p;
    x.solid(DeviceInk.rr(-0.8, -0.88, 1.6, 1.72, 0.16), x.graphite);
    final win = DeviceInk.rr(-0.64, -0.74, 1.28, 1.3, 0.1);
    x.c
      ..drawPath(
        win,
        Paint()
          ..shader = Gradient.radial(const Offset(0, -0.1), 0.9, [
            DeviceInk.mix(p.casing, x.energy, 0.22 * x.lit),
            p.casing,
          ]),
      )
      ..drawPath(win, x.line(x.ink, DeviceInk.inkWidth));
    final gold = DeviceInk.mix(
      DeviceInk.mix(p.gold, p.shellShade, 0.55),
      p.gold,
      x.lit,
    );
    final wake = _ramp(x, 0.9) * 3;
    _rod(x, const Offset(0, -0.74), const Offset(0, 0.1), 0.06, gold);
    for (final sx in const [-0.3, 0.3]) {
      _rod(x, Offset(sx, -0.56), Offset(sx * 0.6, 0.04), 0.04, gold);
    }
    x.glow(const Offset(0, 0.38), 0.4, x.energy, x.lit);
    x.solid(
      DeviceInk.poly(const [
        Offset(-0.14, 0.08),
        Offset(0.14, 0.08),
        Offset(0, 0.4),
      ]),
      gold,
    );
    for (var i = 0; i < 3; i++) {
      final y = -0.56 + i * 0.3;
      final hw = 0.48 - i * 0.11;
      x.solid(
        DeviceInk.rr(-hw, y - 0.06, hw * 2, 0.12, 0.05),
        gold,
        light: 0.4,
      );
      final n = 4 - i;
      final tier = (wake - i).clamp(0.0, 1.0) * x.lit;
      for (var j = 0; j < n; j++) {
        final at = Offset(-hw + 0.1 + j * (hw * 2 - 0.2) / (n - 1), y);
        final on = math.sin(x.t * 3.2 + j * 1.9 + i * 2.3) > -0.1 ? 1.0 : 0.25;
        final k = tier * on;
        if (k > 0.5) x.glow(at, 0.14, x.energy, k);
        x.c.drawCircle(
          at,
          0.045,
          x.fill(DeviceInk.mix(DeviceInk.mix(p.casing, gold, 0.3), p.core, k)),
        );
      }
    }
    for (var i = 0; i < 4; i++) {
      final vx = -0.3 + i * 0.2;
      x.c.drawLine(
        Offset(vx, 0.66),
        Offset(vx, 0.74),
        x.line(DeviceInk.mix(x.graphite, p.core, 0.35), 0.05),
      );
    }
    x.led(const Offset(0.56, 0.7), 0.06);
    x.streak(const Offset(-0.52, -0.62), const Offset(-0.52, 0.0), alpha: 0.25);
  }

  /// Wind turbine: a tapered white tower with a three-blade rotor. Off:
  /// blades parked. On: the rotor winds up slowly to cruising speed and a
  /// faint sweep ring appears; the hub light glows.
  static void windTurbine(DeviceInk x) {
    x.solid(DeviceInk.rr(-0.42, 0.72, 0.84, 0.14, 0.05), x.graphite);
    x.solid(
      DeviceInk.poly(const [
        Offset(-0.06, -0.36),
        Offset(0.06, -0.36),
        Offset(0.13, 0.76),
        Offset(-0.13, 0.76),
      ]),
      x.shell,
      light: 0.3,
    );
    const hub = Offset(0, -0.38);
    final sp = SigDeviceExpansionA.speed(x, 1.1);
    if (sp > 0.4) {
      x.c.drawCircle(
        hub,
        0.56,
        x.line(x.energy.withValues(alpha: 0.5 * sp), 0.05),
      );
    }
    x.solid(DeviceInk.rr(-0.14, -0.5, 0.42, 0.22, 0.08), x.graphite);
    x.c
      ..save()
      ..translate(hub.dx, hub.dy)
      ..rotate(SigDeviceExpansionA.angle(x, -math.pi / 2, 5.5, 1.1));
    for (var i = 0; i < 3; i++) {
      x.c
        ..save()
        ..rotate(i * 2 * math.pi / 3);
      final blade = Path()
        ..moveTo(0.06, -0.06)
        ..quadraticBezierTo(0.3, -0.1, 0.58, -0.02)
        ..lineTo(0.58, 0.01)
        ..quadraticBezierTo(0.3, 0.07, 0.06, 0.06)
        ..close();
      x.c
        ..drawPath(blade, x.fill(x.shell.withValues(alpha: 1 - 0.35 * sp)))
        ..drawPath(blade, x.line(x.ink, DeviceInk.inkWidth * 0.7));
      x.c.restore();
    }
    x.c.restore();
    x.solid(DeviceInk.circle(hub.dx, hub.dy, 0.1), x.shell, light: 0.4);
    x.led(hub, 0.045);
    x.streak(const Offset(-0.02, -0.2), const Offset(-0.07, 0.6), width: 0.04);
  }

  /// Maglev gyro: a gyroscope cage resting on a magnet plinth. Off: it
  /// sits on the plinth, rings still. On: it lifts off, hovers over a
  /// glowing field gap and its inner rings precess.
  static void maglevGyro(DeviceInk x) {
    final p = x.p;
    final lift = SigDeviceExpansionA.ease(_ramp(x, 0.6)) * x.lit;
    final hover = x.on ? 0.03 * math.sin(x.s.running * 2.4) * lift : 0.0;
    final c0 = Offset(0, 0.0 - 0.16 * lift + hover);
    x.solid(DeviceInk.rr(-0.78, 0.5, 1.56, 0.32, 0.12), x.graphite);
    for (final sx in const [-1.0, 1.0]) {
      x.solid(
        DeviceInk.rr(sx * 0.42 - 0.16, 0.42, 0.32, 0.12, 0.04),
        p.materials[5],
      );
    }
    if (lift > 0) {
      for (var k = 0; k < 3; k++) {
        final w = 0.4 + k * 0.22 + 0.04 * math.sin(x.t * 5 + k);
        x.c.drawOval(
          Rect.fromCenter(center: const Offset(0, 0.44), width: w, height: 0.1),
          x.line(x.energy.withValues(alpha: 0.6 * lift / (k + 1)), 0.04),
        );
      }
    }
    x.glow(c0, 0.8, x.energy, lift * 0.7);
    final a = SigDeviceExpansionA.angle(x, 0.9, 4, 0.6);
    final ringA = Rect.fromCenter(
      center: c0,
      width: math.max(0.06, 0.84 * math.cos(a).abs()),
      height: 0.84,
    );
    final ringB = Rect.fromCenter(
      center: c0,
      width: 0.84,
      height: math.max(0.06, 0.84 * math.sin(a * 0.7 + 0.6).abs()),
    );
    final metal = DeviceInk.mix(p.shellShade, x.shell, 0.4);
    for (final (r, colour) in [(ringB, metal), (ringA, p.gold)]) {
      x.c
        ..drawOval(r, x.line(x.ink, 0.13))
        ..drawOval(r, x.line(colour, 0.07));
    }
    x.c
      ..drawCircle(c0, 0.52, x.line(x.ink, 0.18))
      ..drawCircle(c0, 0.52, x.line(x.shell, 0.11));
    x.c
      ..drawCircle(c0, 0.13, x.fill(SigDeviceExpansionA.glass(x, lift)))
      ..drawCircle(c0, 0.13, x.line(x.ink, DeviceInk.inkWidth * 0.8));
    if (lift > 0) {
      x.c.drawCircle(c0 + const Offset(-0.04, -0.04), 0.04, x.fill(p.core));
    }
    x.streak(c0 + const Offset(-0.44, -0.2), c0 + const Offset(-0.24, -0.44));
    x.led(const Offset(0, 0.66), 0.055);
  }

  /// Relay satellite: a gold-foil bus with two solar wings and a dish.
  /// Off: dark cells, quiet feed. On: the wing cells charge from the body
  /// outwards one by one, the feed tip lights and it drifts gently.
  static void satellite(DeviceInk x) {
    final p = x.p;
    final charge = _ramp(x, 1.2) * 3;
    final drift = x.on ? math.sin(x.s.running * 1.5) * 0.03 * x.lit : 0.0;
    x.c
      ..save()
      ..translate(0, drift);
    for (final sx in const [-1.0, 1.0]) {
      _rod(
        x,
        Offset(sx * 0.24, -0.04),
        Offset(sx * 0.36, -0.04),
        0.06,
        x.graphite,
      );
      final l = sx < 0 ? -0.96 : 0.34;
      x.solid(DeviceInk.rr(l, -0.24, 0.62, 0.42, 0.04), x.graphite);
      for (var k = 0; k < 3; k++) {
        final cx = sx * (0.46 + k * 0.19);
        final lv = (charge - k).clamp(0.0, 1.0) * x.lit;
        x.c.drawRect(
          Rect.fromCenter(center: Offset(cx, -0.03), width: 0.15, height: 0.34),
          x.fill(SigDeviceExpansionA.glass(x, 0.8 * lv)),
        );
        if (lv >= 1) {
          x.c.drawLine(
            Offset(cx - 0.04, -0.16),
            Offset(cx - 0.04, 0.1),
            x.line(p.core.withValues(alpha: 0.5), 0.025),
          );
        }
      }
    }
    final foil = DeviceInk.mix(p.gold, p.shellShade, 0.3);
    x.solid(DeviceInk.rr(-0.25, -0.34, 0.5, 0.64, 0.08), foil, light: 0.35);
    x.c.drawPath(
      Path()
        ..moveTo(-0.18, -0.24)
        ..lineTo(0.02, -0.06)
        ..lineTo(-0.1, 0.2),
      x.line(DeviceInk.mix(foil, x.ink, 0.4), 0.025),
    );
    _rod(x, const Offset(0, 0.3), const Offset(0, 0.5), 0.05, x.graphite);
    // Dish facing up with its feed.
    final dish = Path()
      ..addArc(
        Rect.fromCenter(
          center: const Offset(0, -0.62),
          width: 0.66,
          height: 0.4,
        ),
        0,
        math.pi,
      )
      ..close();
    _rod(x, const Offset(0, -0.34), const Offset(0, -0.44), 0.08, x.graphite);
    x.solid(dish, x.shell, light: 0.4);
    _rod(x, const Offset(0, -0.58), const Offset(0, -0.84), 0.04, x.graphite);
    x.led(const Offset(0, -0.86), 0.06);
    x.led(const Offset(0.12, 0.18), 0.05);
    x.c.restore();
  }

  /// Fusion reactor: a tokamak ring on legs with field coils and a
  /// central solenoid. Off: a dark empty channel. On: a spark races round
  /// the channel, then the plasma loop brightens to full.
  static void fusionReactor(DeviceInk x) {
    final p = x.p;
    x.solid(DeviceInk.rr(-0.82, 0.7, 1.64, 0.16, 0.06), x.graphite);
    for (final sx in const [-0.56, 0.0, 0.56]) {
      _rod(x, Offset(sx, 0.2), Offset(sx * 1.1, 0.72), 0.08, x.graphite);
    }
    const c0 = Offset(0, -0.08);
    x.solid(
      Path()..addOval(
        Rect.fromCenter(
          center: c0 + const Offset(0, 0.14),
          width: 1.8,
          height: 0.98,
        ),
      ),
      DeviceInk.mix(x.graphite, x.ink, 0.3),
    );
    x.solid(
      Path()..addOval(Rect.fromCenter(center: c0, width: 1.8, height: 0.98)),
      DeviceInk.mix(x.graphite, p.shellShade, 0.45),
      light: 0.35,
    );
    final hole = Rect.fromCenter(center: c0, width: 0.72, height: 0.34);
    x.c.drawOval(hole, x.fill(p.casing));
    final loop = Rect.fromCenter(center: c0, width: 1.26, height: 0.66);
    x.c.drawOval(loop, x.line(p.casing, 0.2));
    final heat = _ramp(x, 1.0) * x.lit;
    x.glow(c0, 1.0, x.energy, heat * 0.6);
    if (heat > 0) {
      x.c
        ..drawOval(loop, x.line(x.energy.withValues(alpha: heat), 0.15))
        ..drawOval(loop, x.line(p.core.withValues(alpha: heat * 0.8), 0.035));
      final a = x.s.running * 3.2;
      final at = c0 + Offset(math.cos(a) * 0.63, math.sin(a) * 0.33);
      x.glow(at, 0.3, p.core, x.lit);
    }
    final coil = DeviceInk.mix(p.shellShade, x.shell, 0.45);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 + math.pi / 8;
      // Coils clamp the outer rim only, leaving the plasma visible.
      final d = Offset(math.cos(a), math.sin(a));
      _rod(
        x,
        c0 + Offset(d.dx * 0.74, d.dy * 0.4),
        c0 + Offset(d.dx * 0.9, d.dy * 0.5),
        0.1,
        coil,
      );
    }
    x.solid(DeviceInk.rr(-0.11, -0.62, 0.22, 0.56, 0.06), x.shell, light: 0.4);
    x.led(const Offset(0, -0.56), 0.06);
    x.streak(const Offset(-0.7, -0.3), const Offset(-0.3, -0.5), alpha: 0.35);
  }
}
