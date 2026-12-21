import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/game/board/sig_device_ink.dart';
import 'package:snap_circuit/game/board/sig_device_life.dart';

/// How each [LifePart] draws (Phase 18F): power-up, running and
/// shutdown, in the illustration's −1…1 box. Cheap: a few circles, arcs
/// and lines per part, no allocations beyond paints.
abstract final class LifeInk {
  static double ease(double k) {
    final c = k.clamp(0.0, 1.0);
    return 1 - (1 - c) * (1 - c);
  }

  static void glow(DeviceInk x, Offset at, double r, Color c, double a) {
    if (a <= 0 || r <= 0) return;
    x.c.drawCircle(
      at,
      r,
      Paint()
        ..shader = Gradient.radial(at, r, [
          c.withValues(alpha: a),
          c.withValues(alpha: 0),
        ]),
    );
  }

  static void eye(DeviceInk x, LifeSpot spot, double? up, double? off) {
    // Open over 0.18 s; blink every ~3.7 s; close over 0.4 s.
    double open;
    if (up != null) {
      open = ease(up / 0.18);
      final phase = (x.t + spot.at.dx * 1.7) % 3.7;
      if (up > 1 && phase < 0.12) open *= (phase - 0.06).abs() / 0.06;
    } else {
      open = 1 - ease((off ?? 1) / 0.4);
    }
    if (open <= 0.01) return;
    final r = spot.size;
    glow(x, spot.at, r * 2.2, x.energy, 0.35 * open);
    x.c.drawOval(
      Rect.fromCenter(center: spot.at, width: r * 1.5, height: r * 1.5 * open),
      Paint()..color = x.p.core.withValues(alpha: 0.85 * open),
    );
  }

  static void bulb(
    DeviceInk x,
    LifeSpot spot,
    double? up,
    double? off, {
    required bool neon,
  }) {
    final r = spot.size;
    if (up == null) {
      // Afterglow: cools from amber to nothing.
      final k = 1 - ((off ?? 1) / SigDeviceLife.shutdown).clamp(0.0, 1.0);
      glow(x, spot.at, r * 1.4, x.p.warning, 0.55 * k * k);
      return;
    }
    var warm = ease(up / 0.5);
    if (neon && up < 0.3) {
      // Two quick flickers before the tube holds.
      warm *= (up * 20).floor().isEven ? 1 : 0.25;
    }
    final colour = Color.lerp(x.p.warning, x.p.core, warm) ?? x.p.core;
    final breathe = up > 1 && !x.s.calm ? 0.9 + 0.1 * math.sin(x.t * 2.4) : 1.0;
    glow(x, spot.at, r * (1.3 + 0.6 * warm), x.energy, 0.35 * warm * breathe);
    glow(x, spot.at, r * (0.7 + 0.3 * warm), colour, 0.85 * breathe);
  }

  /// Rotor angle (radians) and speed share 0…1 at [up] or [off] seconds.
  static (double, double) spin(double? up, double? off) {
    const top = 26.0; // rad/s at full speed
    if (up != null) {
      const ramp = SigDeviceLife.spinUp;
      final angle = up < ramp
          ? top * up * up / (2 * ramp)
          : top * (up - ramp / 2);
      return (angle, math.min(1, up / ramp));
    }
    final t = (off ?? SigDeviceLife.shutdown).clamp(
      0.0,
      SigDeviceLife.shutdown,
    );
    final angle = top * (t - t * t / (2 * SigDeviceLife.shutdown));
    return (angle, 1 - t / SigDeviceLife.shutdown);
  }

  static void rotor(DeviceInk x, LifeSpot spot, double? up, double? off) {
    final (angle, speed) = spin(up, off);
    if (speed <= 0.01) return;
    final r = spot.size;
    // A motion disc (the blur of the blades), then bright blade streaks.
    x.c.drawCircle(
      spot.at,
      r * 0.85,
      Paint()..color = x.p.core.withValues(alpha: 0.16 * speed),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.22
      ..strokeCap = StrokeCap.round
      ..color = x.p.core.withValues(alpha: 0.62 * speed);
    final sweep = 0.35 + 0.9 * speed;
    for (var i = 0; i < spot.count; i++) {
      final a = angle + i * 2 * math.pi / spot.count;
      x.c.drawArc(
        Rect.fromCircle(center: spot.at, radius: r * 0.78),
        a,
        sweep / spot.count * 2,
        false,
        paint,
      );
    }
    glow(x, spot.at, r * 0.45, x.energy, 0.4 * speed);
  }

  static void meter(DeviceInk x, LifeSpot spot, double? up, double? off) {
    final n = math.max(1, spot.count);
    final h = spot.size * 2;
    final w = spot.size * 0.55;
    final gap = h / n;
    final double filled;
    if (up != null) {
      filled = n * ease(up / 0.6);
    } else {
      filled = n * (1 - ((off ?? 1) / 0.5).clamp(0.0, 1.0));
    }
    final full = up != null && up >= 0.6 && up < 0.85;
    final shimmer = up != null && up > 1 && !x.s.calm
        ? ((x.t * 0.6) % 1.4)
        : -1.0;
    for (var i = 0; i < n; i++) {
      final level = (filled - i).clamp(0.0, 1.0);
      if (level <= 0) continue;
      final y = spot.at.dy + h / 2 - gap * (i + 0.5);
      final band = Rect.fromCenter(
        center: Offset(spot.at.dx, y),
        width: w,
        height: gap * 0.62,
      );
      final lit = full ? 1.0 : 0.75;
      final crest = shimmer >= 0 && ((shimmer - i / n).abs() < 0.12) ? 0.25 : 0;
      x.c.drawRRect(
        RRect.fromRectAndRadius(band, Radius.circular(gap * 0.2)),
        Paint()
          ..color = (Color.lerp(x.energy, x.p.core, 0.35 + crest) ?? x.energy)
              .withValues(alpha: lit * level),
      );
    }
    if (full) glow(x, spot.at, spot.size * 1.4, x.energy, 0.35);
  }

  static void core(DeviceInk x, LifeSpot spot, double? up, double? off) {
    final r = spot.size;
    if (up == null) {
      final k = 1 - ((off ?? 1) / 0.5).clamp(0.0, 1.0);
      glow(x, spot.at, r * (0.4 + 0.8 * k), x.energy, 0.6 * k);
      return;
    }
    if (up < 0.6) {
      final k = up / 0.6;
      x.c.drawCircle(
        spot.at,
        r * (0.6 + 1.4 * k),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.18 * (1 - k)
          ..color = x.p.core.withValues(alpha: 0.8 * (1 - k)),
      );
    }
    final breathe = 0.75 + 0.25 * math.sin(x.t * 2.2 + spot.at.dx);
    glow(x, spot.at, r * 1.2, x.energy, 0.45 * breathe * ease(up / 0.3));
    glow(x, spot.at, r * 0.5, x.p.core, 0.7 * ease(up / 0.3));
  }

  static void arc(DeviceInk x, LifeSpot spot, double up) {
    final window = (x.t * 9).floor();
    final count = up < 0.4 ? 4 : 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = spot.size * 0.07
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = x.p.core.withValues(alpha: 0.85);
    for (var i = 0; i < count; i++) {
      final seed = window * 31 + i * 7 + spot.at.dx.hashCode;
      final a = hash(seed) * 2 * math.pi;
      final len = spot.size * (0.7 + 0.5 * hash(seed + 3));
      final dir = Offset(math.cos(a), math.sin(a));
      final normal = Offset(-dir.dy, dir.dx);
      final path = Path()..moveTo(spot.at.dx, spot.at.dy);
      for (var j = 1; j <= 3; j++) {
        final jag = (j.isEven ? 1 : -1) * spot.size * 0.15 * hash(seed + j);
        final at = spot.at + dir * (len * j / 3) + normal * jag;
        path.lineTo(at.dx, at.dy);
      }
      x.c.drawPath(path, paint);
    }
  }

  static void beam(DeviceInk x, LifeSpot spot, double? up, double? off) {
    final reach = up != null
        ? ease(up / 0.3)
        : 1 - ((off ?? 1) / 0.3).clamp(0.0, 1.0);
    if (reach <= 0) return;
    final dir = Offset(math.cos(spot.angle), math.sin(spot.angle));
    final end = spot.at + dir * (spot.size * reach);
    final flicker = x.s.calm ? 1.0 : 0.85 + 0.15 * math.sin(x.t * 31);
    x.c
      ..drawLine(
        spot.at,
        end,
        Paint()
          ..strokeWidth = spot.size * 0.22
          ..strokeCap = StrokeCap.round
          ..color = x.energy.withValues(alpha: 0.45 * flicker),
      )
      ..drawLine(
        spot.at,
        end,
        Paint()
          ..strokeWidth = spot.size * 0.07
          ..strokeCap = StrokeCap.round
          ..color = x.p.core.withValues(alpha: 0.9 * flicker),
      );
  }

  static void beacon(DeviceInk x, LifeSpot spot, double up) {
    final bool lit;
    if (up < 0.5) {
      lit = (up / 0.125).floor().isEven;
    } else {
      lit = (x.t + spot.at.dy) % 1.6 < 0.8;
    }
    if (!lit) return;
    glow(x, spot.at, spot.size * 2.4, x.energy, 0.55);
    x.c.drawCircle(spot.at, spot.size * 0.7, Paint()..color = x.p.core);
  }

  static void screen(DeviceInk x, LifeSpot spot, double up) {
    final r = spot.size;
    final box = Rect.fromCircle(center: spot.at, radius: r);
    final sweep = up < 0.5 ? up / 0.5 : ((x.t * 0.5) % 1.0);
    final y = box.top + box.height * sweep;
    final strength = up < 0.5 ? 0.8 : 0.35;
    x.c.drawLine(
      Offset(box.left, y),
      Offset(box.right, y),
      Paint()
        ..strokeWidth = r * 0.1
        ..color = x.p.core.withValues(alpha: strength),
    );
    glow(x, spot.at, r * 1.1, x.energy, 0.25 * ease(up / 0.4));
  }

  static double hash(int n) {
    var v = (n * 0x9E3779B1) & 0x7FFFFFFF;
    v = ((v ^ (v >> 15)) * 0x2C1B3C6D) & 0x7FFFFFFF;
    v ^= v >> 13;
    return (v & 0xFFFF) / 0xFFFF;
  }
}
