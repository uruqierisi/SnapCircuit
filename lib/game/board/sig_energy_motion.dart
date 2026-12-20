import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/board/sig_pulses.dart';
import 'package:snap_circuit/game/energy/energy_kind.dart';

/// The travelling pulse of each energy identity (Phase 18E, owner brief
/// §3): the same timing and path as the classic comet, with the
/// identity's own movement on top. Only the pulse differs; the lit
/// conductors stay in the settled-board cache.
abstract final class SigEnergyMotion {
  /// Draws the pulse of [leg]'s channel at progress [k] and time [now].
  static void pulse(
    Canvas c,
    SignaturePalette p,
    SigLeg leg,
    double k,
    double tile,
    double now,
  ) {
    final energy = p.energyOf(leg.channel);
    final core = p.coreOf(leg.channel);
    final motion = p.kindOf(leg.channel)?.motion;
    if (motion == null) {
      SigPulses.comet(c, leg, k, tile, energy, core, 0.95);
      return;
    }
    final w = tile * SigGeometry.litBand;
    switch (motion) {
      case EnergyMotion.arcs:
        _comet(c, leg, k, w, energy, core, tail: 0.2);
        _arc(c, leg, k, w, core, now);
      case EnergyMotion.sparks:
        _comet(c, leg, k, w, energy, core, tail: 0.32);
        _trail(c, leg, k, w, energy, count: 2, gap: 0.09, side: 0.5);
      case EnergyMotion.flow:
        _comet(c, leg, k, w, energy, core, tail: 0.55, head: 0.42);
      case EnergyMotion.doublePulse:
        _comet(c, leg, k, w, energy, core, tail: 0.16);
        if (k > 0.22) {
          _comet(c, leg, k - 0.22, w, energy, core, tail: 0.12, alpha: 0.7);
        }
      case EnergyMotion.waves:
        final swell = 1 + 0.28 * math.sin(now * 9);
        _comet(c, leg, k, w, energy, core, tail: 0.3, halo: 1.3 * swell);
      case EnergyMotion.shimmer:
        _comet(c, leg, k, w, energy, core, tail: 0.42, width: 0.5);
        _glint(c, leg.at(k), w, core, now);
      case EnergyMotion.motes:
        _comet(c, leg, k, w, energy, core, tail: 0.28);
        _trail(c, leg, k, w, core, count: 3, gap: 0.08, side: 0);
      case EnergyMotion.sweep:
        final sway = 0.45 * math.sin(now * 10 + k * 6);
        _comet(c, leg, k, w, energy, core, tail: 0.3, offset: sway);
    }
  }

  static void _comet(
    Canvas c,
    SigLeg leg,
    double k,
    double w,
    Color energy,
    Color core, {
    required double tail,
    double head = 0.5,
    double halo = 1.3,
    double width = 0.8,
    double alpha = 0.95,
    double offset = 0,
  }) {
    final shift = offset == 0 ? Offset.zero : _normal(leg, k) * (w * offset);
    final at = leg.at(k) + shift;
    final from = leg.at(math.max(0, k - tail)) + shift;
    if ((at - from).distance > 0.5) {
      c.drawLine(
        from,
        at,
        Paint()
          ..strokeWidth = w * width
          ..strokeCap = StrokeCap.round
          ..shader = Gradient.linear(from, at, [
            core.withValues(alpha: 0),
            core.withValues(alpha: alpha),
          ]),
      );
    }
    c
      ..drawCircle(
        at,
        w * halo,
        Paint()
          ..shader = Gradient.radial(at, w * halo, [
            energy.withValues(alpha: 0.7 * alpha),
            energy.withValues(alpha: 0),
          ]),
      )
      ..drawCircle(
        at,
        w * head,
        Paint()..color = core.withValues(alpha: alpha),
      );
  }

  /// A small two-segment arc jumping off the head (Electric Blue).
  static void _arc(
    Canvas c,
    SigLeg leg,
    double k,
    double w,
    Color core,
    double now,
  ) {
    final flick = (now * 14).floor();
    if (flick.isOdd) return;
    final side = flick % 4 == 0 ? 1.0 : -1.0;
    final n = _normal(leg, k) * side;
    final at = leg.at(k);
    final mid = at + n * (w * 1.1) + (at - leg.at(math.max(0, k - 0.06)));
    c.drawPath(
      Path()
        ..moveTo(at.dx, at.dy)
        ..lineTo(mid.dx, mid.dy)
        ..lineTo(mid.dx + n.dx * w * 0.8, mid.dy + n.dy * w * 0.8),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.22
        ..strokeCap = StrokeCap.round
        ..color = core.withValues(alpha: 0.85),
    );
  }

  /// Small dots shed behind the head.
  static void _trail(
    Canvas c,
    SigLeg leg,
    double k,
    double w,
    Color colour, {
    required int count,
    required double gap,
    required double side,
  }) {
    for (var i = 1; i <= count; i++) {
      final t = k - gap * i;
      if (t < 0) return;
      final n = _normal(leg, t) * (w * side * (i.isOdd ? 1 : -1));
      c.drawCircle(
        leg.at(t) + n,
        w * (0.3 - 0.06 * i),
        Paint()..color = colour.withValues(alpha: 0.8 - 0.2 * i),
      );
    }
  }

  /// A four-point glint that twinkles on the head (Cryo Cyan).
  static void _glint(Canvas c, Offset at, double w, Color core, double now) {
    final r = w * (0.9 + 0.5 * math.sin(now * 16).abs());
    final paint = Paint()
      ..strokeWidth = w * 0.14
      ..strokeCap = StrokeCap.round
      ..color = core.withValues(alpha: 0.8);
    c
      ..drawLine(at.translate(-r, 0), at.translate(r, 0), paint)
      ..drawLine(at.translate(0, -r), at.translate(0, r), paint);
  }

  /// Unit normal of [leg] at progress [k].
  static Offset _normal(SigLeg leg, double k) {
    final a = leg.at(math.max(0, k - 0.02));
    final b = leg.at(math.min(1, k + 0.02));
    final d = b - a;
    final len = d.distance;
    return len < 1e-6 ? Offset.zero : Offset(-d.dy / len, d.dx / len);
  }
}
