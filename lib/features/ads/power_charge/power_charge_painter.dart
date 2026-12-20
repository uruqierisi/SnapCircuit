import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/features/rewards/scene_frame.dart';

/// Fixtures measured on `power_charge_lab.webp` (1024 × 1536, Phase 18E),
/// as fractions of the image.
abstract final class PowerChargeFixtures {
  /// Centres of the three glass chambers, their glass top and bottom and
  /// half width.
  static const List<double> chambers = [0.268, 0.502, 0.732];
  static const double glassTop = 0.392;
  static const double glassBottom = 0.612;
  static const double glassHalf = 0.072;

  /// The gold ring on each chamber's base, where its milestone lights.
  static const double baseLight = 0.648;

  /// The generator core (centre and radius as a width fraction).
  static const Offset core = Offset(0.5, 0.131);
  static const double coreRadius = 0.135;

  /// The cable from each chamber's cap up into the core.
  static const List<List<Offset>> cables = [
    [
      Offset(0.268, 0.345),
      Offset(0.282, 0.292),
      Offset(0.33, 0.255),
      Offset(0.372, 0.236),
    ],
    [Offset(0.502, 0.345), Offset(0.5, 0.25)],
    [
      Offset(0.732, 0.345),
      Offset(0.718, 0.292),
      Offset(0.67, 0.255),
      Offset(0.628, 0.236),
    ],
  ];

  /// Floor line in front of the chambers.
  static const double floor = 0.665;
}

/// The live part of the POWER CHARGE scene: chamber fills, the current
/// into the core, the milestone lights and the final surge. Everything
/// else is the approved still art. [charged] chambers are full; chamber
/// [charging] (if any) is at [fill] 0…1 and its current at [current]
/// 0…1 along its cable; [surge] 0…1 is the all-charged burst.
class PowerChargePainter extends CustomPainter {
  PowerChargePainter({
    required this.frame,
    required this.energy,
    required this.gold,
    required this.charged,
    required this.time,
    this.charging,
    this.fill = 0,
    this.current = 0,
    this.lightUp = 0,
    this.surge = 0,
    this.still = false,
  });

  final SceneFrame frame;
  final Color energy;
  final Color gold;
  final int charged;
  final int? charging;
  final double fill;
  final double current;
  final double lightUp;
  final double surge;
  final double time;
  final bool still;

  final Paint _glow = Paint();
  final Paint _solid = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < PowerChargeFixtures.chambers.length; i++) {
      final level = i < charged ? 1.0 : (i == charging ? fill : 0.0);
      if (level > 0) _chamber(canvas, i, level);
      final lit = i < charged ? 1.0 : (i == charging ? lightUp : 0.0);
      _base(canvas, i, lit);
      if (i < charged) _flow(canvas, i);
    }
    if (charging case final i? when current > 0 && current < 1) {
      _current(canvas, i, current);
    }
    final level =
        (charged + (charging == null ? 0 : current.clamp(0, 1))) /
        PowerChargeFixtures.chambers.length;
    _core(canvas, level);
    if (surge > 0 && surge < 1) _surge(canvas, surge);
  }

  Rect _glass(int i) {
    final f = frame;
    final cx = PowerChargeFixtures.chambers[i];
    const h = PowerChargeFixtures.glassHalf;
    return Rect.fromPoints(
      f.at(cx - h, PowerChargeFixtures.glassTop),
      f.at(cx + h, PowerChargeFixtures.glassBottom),
    );
  }

  /// Glowing charge rising inside chamber [i] to [level], with bubbles.
  void _chamber(Canvas c, int i, double level) {
    final g = _glass(i);
    final top = g.bottom - g.height * level;
    final body = Rect.fromLTRB(g.left, top, g.right, g.bottom);
    final breathe = still ? 1.0 : 0.85 + 0.15 * math.sin(time * 2.4 + i);
    c
      ..drawRect(
        body.inflate(g.width * 0.18),
        _glow
          ..color = energy.withValues(alpha: 0.32 * breathe)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, g.width * 0.3),
      )
      ..drawRect(
        body,
        _solid
          ..maskFilter = null
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              energy.withValues(alpha: 0.85),
              Color.lerp(energy, Colors.white, 0.35)!.withValues(alpha: 0.55),
            ],
          ).createShader(body),
      );
    _solid.shader = null;
    // The bright meniscus at the top of the charge.
    c.drawLine(
      Offset(g.left + 2, top),
      Offset(g.right - 2, top),
      _solid
        ..color = Colors.white.withValues(alpha: 0.8 * breathe)
        ..strokeWidth = g.width * 0.05,
    );
    if (still) return;
    // Bubbles: a fixed set per chamber, rising and wrapping.
    for (var b = 0; b < 7; b++) {
      final seed = i * 7 + b;
      final x = g.left + g.width * (0.15 + 0.7 * ((seed * 0.618) % 1));
      final rise = (time * (0.18 + 0.05 * (b % 3)) + seed * 0.37) % 1;
      final y = g.bottom - (g.bottom - top) * rise;
      c.drawCircle(
        Offset(x, y),
        g.width * (0.025 + 0.015 * (b % 3)),
        _solid..color = Colors.white.withValues(alpha: 0.5 * (1 - rise)),
      );
    }
  }

  /// The milestone light on chamber [i]'s base ring.
  void _base(Canvas c, int i, double lit) {
    final at = frame.at(
      PowerChargeFixtures.chambers[i],
      PowerChargeFixtures.baseLight,
    );
    final r = frame.w(0.018);
    final pop = lit > 0 && lit < 1 ? 1 + 0.6 * math.sin(lit * math.pi) : 1.0;
    final colour = Color.lerp(energy, gold, lit)!;
    if (lit > 0) {
      c.drawCircle(
        at,
        r * 2.6 * pop,
        _glow
          ..color = colour.withValues(alpha: 0.55 * lit)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 1.6),
      );
    }
    c.drawCircle(
      at,
      r * 0.75,
      _solid
        ..color = lit > 0
            ? Color.lerp(colour, Colors.white, 0.4)!
            : Colors.black.withValues(alpha: 0.35),
    );
  }

  /// Slow pulses up a charged chamber's cable into the core.
  void _flow(Canvas c, int i) {
    if (still) return;
    final k = (time * 0.45 + i * 0.33) % 1;
    _dot(c, i, k, 0.55 * math.sin(k * math.pi), 0.9);
  }

  /// The charging current: a bright head with a tail along cable [i].
  void _current(Canvas c, int i, double k) {
    for (var t = 0; t < 6; t++) {
      final at = k - t * 0.05;
      if (at < 0) break;
      _dot(c, i, at, 1 - t / 6, 1.6 - t * 0.18);
    }
  }

  void _dot(Canvas c, int i, double k, double alpha, double scale) {
    final p = _along(PowerChargeFixtures.cables[i], k);
    final r = frame.w(0.012) * scale;
    c
      ..drawCircle(
        p,
        r * 1.8,
        _glow
          ..color = energy.withValues(alpha: alpha)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r),
      )
      ..drawCircle(
        p,
        r * 0.55,
        _solid..color = Colors.white.withValues(alpha: alpha),
      );
  }

  Offset _along(List<Offset> path, double k) {
    final pts = [for (final f in path) frame.point(f)];
    var total = 0.0;
    for (var i = 1; i < pts.length; i++) {
      total += (pts[i] - pts[i - 1]).distance;
    }
    var d = k.clamp(0.0, 1.0) * total;
    for (var i = 1; i < pts.length; i++) {
      final seg = (pts[i] - pts[i - 1]).distance;
      if (d <= seg) return Offset.lerp(pts[i - 1], pts[i], d / seg)!;
      d -= seg;
    }
    return pts.last;
  }

  /// The core glows brighter with each charged chamber.
  void _core(Canvas c, double level) {
    if (level <= 0) return;
    final at = frame.point(PowerChargeFixtures.core);
    final r = frame.w(PowerChargeFixtures.coreRadius);
    final beat = still ? 1.0 : 0.9 + 0.1 * math.sin(time * 3);
    c.drawCircle(
      at,
      r * 0.95,
      _solid
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.75 * level * beat),
            energy.withValues(alpha: 0.6 * level * beat),
            energy.withValues(alpha: 0),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(Rect.fromCircle(center: at, radius: r * 0.95)),
    );
    _solid.shader = null;
    if (level < 1 || still) return;
    // Fully charged: slow light rays turning inside the glass.
    for (var k = 0; k < 6; k++) {
      final a = time * 0.6 + k * math.pi / 3;
      c.drawLine(
        at,
        at + Offset(math.cos(a), math.sin(a)) * r * 0.8,
        _glow
          ..color = Colors.white.withValues(alpha: 0.35)
          ..strokeWidth = r * 0.06
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.05),
      );
    }
  }

  /// The all-charged surge: two rings racing out from the core.
  void _surge(Canvas c, double k) {
    final at = frame.point(PowerChargeFixtures.core);
    final r = frame.w(PowerChargeFixtures.coreRadius);
    for (final lag in [0.0, 0.18]) {
      final t = ((k - lag) / (1 - lag)).clamp(0.0, 1.0);
      if (t <= 0) continue;
      c.drawCircle(
        at,
        r * (1 + 4 * t),
        _glow
          ..color = Color.lerp(
            energy,
            gold,
            lag * 4,
          )!.withValues(alpha: 0.7 * (1 - t))
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.12 * (1 - t) + 1
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.08),
      );
      _glow.style = PaintingStyle.fill;
    }
  }

  @override
  bool shouldRepaint(PowerChargePainter old) =>
      old.time != time ||
      old.charged != charged ||
      old.charging != charging ||
      old.fill != fill ||
      old.current != current ||
      old.lightUp != lightUp ||
      old.surge != surge ||
      old.frame.image != frame.image;
}
