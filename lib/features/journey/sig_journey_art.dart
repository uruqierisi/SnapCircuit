import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/economy/journey_rewards.dart';
import 'package:snap_circuit/game/progression/player_journey.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// Journey Rewards artwork (Phase 17, D-072), in unit space (−1…1, y
/// down): each node is a terminal on a power line. Checkpoints are copper
/// studs, booster nodes relay capsules, sectors transformer plates and
/// worlds a reactor medallion. A reached node is energised; a waiting
/// claim pulses; locked nodes are dark metal.
abstract final class SigJourneyArt {
  /// The node medallion for [tier] in [state]; [t] drives the pulse.
  static void node(
    Canvas c,
    SignaturePalette p,
    JourneyTier tier,
    JourneyNodeState state, {
    double t = 0,
  }) {
    final ink = SigInk(c, p);
    final live = state != JourneyNodeState.locked;
    final waiting = state == JourneyNodeState.claimable;
    final energy = p.energyOf(0);
    final pulse = waiting ? 0.75 + 0.25 * math.sin(t * 5) : 1.0;
    if (live) ink.glow(Offset.zero, 1.0, energy, waiting ? 0.9 * pulse : 0.35);
    final metal = live ? p.gold : SigInk.mix(p.tray, p.trayRim, 0.4);
    switch (tier) {
      case JourneyTier.checkpoint:
        ink.solid(SigInk.circle(0, 0, 0.5), metal);
        c.drawCircle(
          Offset.zero,
          0.24,
          Paint()..color = live ? p.core : SigInk.mix(p.tray, p.groove, 0.4),
        );
      case JourneyTier.booster:
        final capsule = Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset.zero, width: 1.1, height: 0.7),
              const Radius.circular(0.35),
            ),
          );
        ink.solid(capsule, metal);
        _bolt(c, p, live, 0.42);
      case JourneyTier.sector:
        ink.solid(_hex(0.78), metal);
        ink.solid(_hex(0.52), live ? p.surfaceHigh : p.tray);
        _bolt(c, p, live, 0.5);
      case JourneyTier.world:
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4 + t * (live ? 0.6 : 0);
          c.drawCircle(
            Offset(math.cos(a), math.sin(a)) * 0.78,
            0.11,
            Paint()..color = live ? energy : p.trayRim,
          );
        }
        ink.solid(SigInk.circle(0, 0, 0.66), metal);
        ink.solid(SigInk.circle(0, 0, 0.44), live ? p.surfaceHigh : p.tray);
        _bolt(c, p, live, 0.6);
    }
    if (state == JourneyNodeState.claimed || state == JourneyNodeState.legacy) {
      _tick(c, p);
    }
    if (!live) _lock(c, p);
  }

  /// The power line between two nodes; [lit] when both are reached.
  static void line(
    Canvas c,
    Size size,
    SignaturePalette p, {
    required bool lit,
  }) {
    final x = size.width / 2;
    final groove = Paint()
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round
      ..color = p.groove;
    final trace = Paint()
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = lit ? p.energyOf(0) : SigInk.mix(p.tray, p.trayRim, 0.5);
    c
      ..drawLine(Offset(x, 0), Offset(x, size.height), groove)
      ..drawLine(Offset(x, 0), Offset(x, size.height), trace);
  }

  static Path _hex(double r) {
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final a = math.pi / 6 + i * math.pi / 3;
      final o = Offset(math.cos(a) * r, math.sin(a) * r);
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    return path..close();
  }

  static void _bolt(Canvas c, SignaturePalette p, bool live, double k) {
    c.drawPath(
      SigIcons.bolt(k),
      Paint()..color = live ? p.energyOf(0) : p.trayRim,
    );
  }

  static void _tick(Canvas c, SignaturePalette p) {
    const at = Offset(0.62, 0.62);
    c
      ..drawCircle(at, 0.3, Paint()..color = p.success)
      ..drawPath(
        Path()
          ..moveTo(at.dx - 0.14, at.dy)
          ..lineTo(at.dx - 0.03, at.dy + 0.11)
          ..lineTo(at.dx + 0.15, at.dy - 0.1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.08
          ..strokeCap = StrokeCap.round
          ..color = p.onAccent,
      );
  }

  static void _lock(Canvas c, SignaturePalette p) {
    c
      ..save()
      ..translate(0.62, 0.62)
      ..scale(0.32);
    SigIcons.lock(c, p, p.textMuted);
    c.restore();
  }
}
