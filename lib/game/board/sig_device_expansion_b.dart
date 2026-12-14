import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/board/sig_device_expansion_a.dart';

/// Phase 17 expansion devices, part 2 (D-072).
abstract final class SigDeviceExpansionB {
  static double _ramp(DeviceInk x, double d) => SigDeviceExpansionA.ramp(x, d);

  static void _rod(DeviceInk x, Offset a, Offset b, double w, Color c) =>
      SigDeviceExpansionA.rod(x, a, b, w, c);

  /// Tesla coil: a copper-wound column on a plinth under a torus crown.
  /// Off: quiet copper, no arcs. On: the winding warms and jagged arcs
  /// crackle off the torus, a burst of them as it ignites.
  static void teslaCoil(DeviceInk x) {
    final p = x.p;
    x.solid(DeviceInk.rr(-0.6, 0.52, 1.2, 0.3, 0.1), x.graphite);
    x.solid(
      DeviceInk.rr(-0.36, 0.36, 0.72, 0.2, 0.06),
      DeviceInk.mix(p.shellShade, p.shell, 0.4),
    );
    final copper = DeviceInk.mix(p.materials[4], x.energy, 0.15 * x.lit);
    x.solid(DeviceInk.rr(-0.23, -0.36, 0.46, 0.76, 0.08), copper, light: 0.3);
    for (var i = 0; i < 8; i++) {
      final y = -0.28 + i * 0.085;
      x.c.drawLine(
        Offset(-0.18, y),
        Offset(0.18, y + 0.02),
        x.line(x.ink.withValues(alpha: 0.55), 0.025),
      );
    }
    const crown = Offset(0, -0.54);
    if (x.on) {
      final since = x.s.since;
      final burst = since != null && since < 0.35;
      final seed = (x.t * 16).floor();
      x.glow(crown, 0.9, x.energy, x.lit * 0.7);
      for (var i = 0; i < (burst ? 5 : 3); i++) {
        final a = -math.pi * (0.05 + 0.9 * SigDeviceExpansionA.hash(seed, i));
        final d = Offset(math.cos(a), math.sin(a) * 0.9);
        final from = crown + Offset(d.dx * 0.6, d.dy * 0.16);
        final len = 0.4 + 0.18 * SigDeviceExpansionA.hash(seed, i + 7);
        SigDeviceExpansionA.beam(
          x,
          SigDeviceExpansionA.zap(from, from + d * len, seed + i, 0.09),
          x.lit,
          width: 0.09,
        );
      }
    }
    final torus = Path()
      ..addOval(Rect.fromCenter(center: crown, width: 1.28, height: 0.4));
    x.solid(torus, x.shell, light: 0.4, shade: 0.35);
    x.c.drawOval(
      Rect.fromCenter(
        center: crown + const Offset(0, -0.04),
        width: 0.62,
        height: 0.12,
      ),
      x.line(DeviceInk.mix(x.shell, x.ink, 0.45), 0.04),
    );
    x.streak(const Offset(-0.46, -0.62), const Offset(-0.2, -0.68), alpha: 0.6);
    x.led(const Offset(0.42, 0.67), 0.06);
  }

  /// Robot arm: an orange two-link industrial arm on a turret. Off: folded
  /// down at rest, gripper open. On: it lifts to a raised pose, closes
  /// the gripper, lights the wrist LED and sways gently.
  static void robotArm(DeviceInk x) {
    final p = x.p;
    final orange = p.materials[1];
    final up = SigDeviceExpansionA.ease(_ramp(x, 0.7)) * x.lit;
    final sway = x.on ? math.sin(x.s.running * 1.8) * 0.12 * up : 0.0;
    final a1 = -1.22 - 0.44 * up + sway;
    final a2 = a1 + 2.09 - 0.78 * up - sway * 0.6;
    const s = Offset(-0.34, 0.36);
    final e = s + Offset(math.cos(a1), math.sin(a1)) * 0.72;
    final dir = Offset(math.cos(a2), math.sin(a2));
    final w = e + dir * 0.58;
    x.solid(DeviceInk.rr(-0.84, 0.58, 1.0, 0.26, 0.08), x.graphite);
    x.solid(
      DeviceInk.rr(-0.6, 0.3, 0.52, 0.34, 0.12),
      DeviceInk.mix(p.shellShade, p.shell, 0.4),
    );
    final n = Offset(-dir.dy, dir.dx);
    final open = 0.12 - 0.06 * up;
    for (final k in const [-1.0, 1.0]) {
      _rod(
        x,
        w + n * k * open,
        w + dir * 0.24 + n * k * open * 0.5,
        0.06,
        x.graphite,
      );
    }
    _rod(x, s, e, 0.24, orange);
    _rod(x, e, w, 0.18, orange);
    for (final (at, r) in [(s, 0.15), (e, 0.12)]) {
      x.solid(DeviceInk.circle(at.dx, at.dy, r), x.graphite);
      x.c.drawCircle(
        at,
        r * 0.4,
        x.fill(DeviceInk.mix(x.graphite, p.core, 0.4)),
      );
    }
    x.solid(DeviceInk.circle(w.dx, w.dy, 0.1), x.shell);
    x.led(w, 0.05);
    x.screw(const Offset(-0.7, 0.71), 0.045);
  }

  /// Solar rover: a six-wheeled chassis carrying a solar deck and a mast
  /// camera. Off: dark cells, lens dark, camera facing ahead. On: the
  /// cells light with a travelling shine and the camera pans to scan.
  static void solarRover(DeviceInk x) {
    final p = x.p;
    final boot = _ramp(x, 0.5) * x.lit;
    for (final sx in const [-1.0, 1.0]) {
      _rod(x, Offset(sx * 0.62, 0.6), Offset(sx * 0.2, 0.3), 0.07, x.graphite);
    }
    for (final wx in const [-0.62, 0.0, 0.62]) {
      x.solid(DeviceInk.circle(wx, 0.6, 0.21), x.graphite, light: 0.3);
      x.c.drawCircle(
        Offset(wx, 0.6),
        0.08,
        x.fill(DeviceInk.mix(p.shellShade, x.shell, 0.4)),
      );
    }
    x.solid(DeviceInk.rr(-0.76, 0.06, 1.52, 0.3, 0.1), x.shell, light: 0.3);
    x.led(const Offset(0.6, 0.21), 0.055);
    // Mast and camera head.
    final pan = x.on ? math.sin(x.s.running * 1.4) * boot : 0.0;
    _rod(
      x,
      const Offset(-0.5, -0.1),
      const Offset(-0.5, -0.56),
      0.07,
      x.graphite,
    );
    x.solid(
      DeviceInk.rr(-0.72 + pan * 0.05, -0.8, 0.44, 0.26, 0.08),
      x.shell,
      light: 0.3,
    );
    final lens = Offset(-0.5 + pan * 0.13, -0.67);
    x.glow(lens, 0.25, x.energy, boot);
    SigDeviceExpansionA.pane(x, DeviceInk.circle(lens.dx, lens.dy, 0.07), boot);
    // Solar deck.
    final deck = DeviceInk.poly(const [
      Offset(-0.9, -0.2),
      Offset(0.9, -0.2),
      Offset(0.82, 0.04),
      Offset(-0.82, 0.04),
    ]);
    x.solid(deck, x.graphite);
    final shine = (x.t * 0.8) % 1.6 - 0.3;
    for (var i = 0; i < 6; i++) {
      final l = -0.8 + i * 0.27;
      final lift = math.max(0.0, 1 - ((i / 5) - shine).abs() * 4) * 0.4;
      x.c.drawRect(
        Rect.fromLTRB(l, -0.15, l + 0.23, -0.01),
        x.fill(
          DeviceInk.mix(
            SigDeviceExpansionA.glass(x, 0.8 * boot),
            p.core,
            lift * boot,
          ),
        ),
      );
    }
    x.streak(const Offset(-0.7, -0.17), const Offset(-0.1, -0.17), width: 0.03);
  }

  /// Plasma globe: a glass sphere on a turned base with a central
  /// electrode. Off: smoked glass. On: filaments sprout one by one and
  /// wander from the core to the glass, where they leave bright spots.
  static void plasmaGlobe(DeviceInk x) {
    final p = x.p;
    x.solid(
      DeviceInk.poly(const [
        Offset(-0.36, 0.46),
        Offset(0.36, 0.46),
        Offset(0.56, 0.84),
        Offset(-0.56, 0.84),
      ]),
      x.graphite,
      light: 0.3,
    );
    x.solid(
      DeviceInk.rr(-0.4, 0.38, 0.8, 0.14, 0.05),
      DeviceInk.mix(p.shellShade, p.shell, 0.45),
    );
    const c0 = Offset(0, -0.2);
    const r = 0.66;
    x.glow(c0, 1.05, x.energy, x.lit * 0.55);
    final globe = DeviceInk.circle(c0.dx, c0.dy, r);
    final off = SigDeviceExpansionA.glass(x, 0);
    x.c.drawPath(
      globe,
      Paint()
        ..shader = Gradient.radial(c0, r, [
          DeviceInk.mix(
            DeviceInk.mix(off, p.core, 0.15),
            x.energy,
            0.35 * x.lit,
          ),
          DeviceInk.mix(off, p.casing, 0.3),
        ]),
    );
    x.c.drawLine(c0, const Offset(0, 0.4), x.line(x.ink, 0.08));
    final count = (6 * _ramp(x, 0.5)).ceil();
    final t = x.s.running;
    for (var i = 0; i < count; i++) {
      final a = i * math.pi / 3 + math.sin(t * 0.7 + i * 1.7) * 0.55;
      final d = Offset(math.cos(a), math.sin(a));
      final bend = math.sin(t * 2.3 + i * 2.1) * 0.5;
      final ctl = c0 + Offset(d.dx - d.dy * bend, d.dy + d.dx * bend) * r * 0.5;
      final end = c0 + d * r * 0.93;
      final path = Path()
        ..moveTo(c0.dx, c0.dy)
        ..quadraticBezierTo(ctl.dx, ctl.dy, end.dx, end.dy);
      SigDeviceExpansionA.beam(x, path, x.lit * 0.9, width: 0.05);
      x.glow(end, 0.14, x.energy, x.lit);
    }
    x.c
      ..drawCircle(
        c0,
        0.14,
        x.fill(
          DeviceInk.mix(DeviceInk.mix(p.glassOff, x.shell, 0.4), p.core, x.lit),
        ),
      )
      ..drawCircle(c0, 0.14, x.line(x.ink, DeviceInk.inkWidth * 0.8))
      ..drawPath(globe, x.line(x.ink, DeviceInk.inkWidth));
    x.streak(
      const Offset(-0.44, -0.56),
      const Offset(-0.56, -0.22),
      alpha: 0.6,
    );
  }

  /// Mining drill: an A-frame rig with a hazard-striped motor head and a
  /// spiral bit. Off: the flutes stand still. On: the flutes race down
  /// the bit as it spins up and sparks fly at the tip.
  static void miningDrill(DeviceInk x) {
    final p = x.p;
    final hazard = p.materials[1];
    for (final sx in const [-1.0, 1.0]) {
      _rod(
        x,
        Offset(sx * 0.42, -0.5),
        Offset(sx * 0.72, 0.76),
        0.1,
        x.graphite,
      );
      x.solid(
        DeviceInk.rr(sx * 0.72 - 0.18, 0.7, 0.36, 0.14, 0.05),
        x.graphite,
      );
    }
    final bit = DeviceInk.poly(const [
      Offset(-0.22, -0.34),
      Offset(0.22, -0.34),
      Offset(0.05, 0.7),
      Offset(0, 0.84),
      Offset(-0.05, 0.7),
    ]);
    x.solid(bit, DeviceInk.mix(p.shellShade, x.shell, 0.55), light: 0.35);
    final turn = SigDeviceExpansionA.angle(x, 0, 12, 0.5);
    final shift = (turn * 0.04) % 0.24;
    x.c
      ..save()
      ..clipPath(bit);
    for (var k = -1; k < 6; k++) {
      final y = -0.34 + k * 0.24 + shift;
      x.c.drawLine(Offset(-0.3, y), Offset(0.3, y + 0.16), x.line(x.ink, 0.06));
    }
    x.c.restore();
    x.solid(DeviceInk.rr(-0.17, -0.48, 0.34, 0.18, 0.04), x.graphite);
    final head = DeviceInk.rr(-0.54, -0.88, 1.08, 0.44, 0.12);
    x.solid(head, hazard, light: 0.3);
    x.c
      ..save()
      ..clipPath(head);
    for (var i = -3; i < 5; i++) {
      final dx = i * 0.22;
      x.c.drawLine(
        Offset(dx, -0.44),
        Offset(dx + 0.14, -0.58),
        x.line(x.ink, 0.06),
      );
    }
    x.c.restore();
    x.c.drawPath(head, x.line(x.ink, DeviceInk.inkWidth));
    x.led(const Offset(-0.32, -0.7), 0.065);
    if (x.on) {
      final seed = (x.t * 12).floor();
      for (var i = 0; i < 4; i++) {
        final a = -math.pi * SigDeviceExpansionA.hash(seed, i);
        final at =
            const Offset(0, 0.8) +
            Offset(math.cos(a), math.sin(a) * 0.6) * 0.22;
        x.c.drawCircle(at, 0.04, x.fill(DeviceInk.mix(x.energy, p.core, 0.5)));
      }
      x.glow(const Offset(0, 0.82), 0.35, x.energy, x.lit * 0.7);
    }
  }
}
