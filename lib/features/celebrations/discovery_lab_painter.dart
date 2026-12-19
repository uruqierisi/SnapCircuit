import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/rendering.dart';
import 'package:snap_circuit/features/celebrations/celebration_painters.dart';
import 'package:snap_circuit/features/celebrations/celebration_timeline.dart';
import 'package:snap_circuit/features/rewards/scene_frame.dart';
import 'package:snap_circuit/game/circuit/receiver.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';

/// How a device shows it is alive on the lab platform: lamps throw light,
/// fans push air, robots hop and scan, cells fill with charge.
DeviceKind labStyleOf(DeviceModel d) =>
    d.family ??
    switch (d) {
      DeviceModel.lamp || DeviceModel.neonLamp => DeviceKind.lamp,
      DeviceModel.robot || DeviceModel.advancedRobot => DeviceKind.robot,
      DeviceModel.fan || DeviceModel.industrialFan => DeviceKind.fan,
      _ => DeviceKind.battery,
    };

/// The Discovery Lab's live layer (Phase 18C) over the illustrated lab:
/// energy runs from the two floor sockets into the platform (the charge),
/// the ceiling lamp and the platform ring light at ignition, the device
/// switches on from its unpowered grade, and then shows its own
/// activation. Slow, soft motion; no strobing.
class DiscoveryLabPainter extends CustomPainter {
  DiscoveryLabPainter({
    required this.frame,
    required this.t,
    required this.time,
    required this.art,
    required this.style,
    required this.colour,
    required this.warm,
    this.extentFraction = 0.18,
  });

  /// The device's half-size as a fraction of the art's width.
  final double extentFraction;

  final SceneFrame frame;

  /// Reveal progress (CelebrationTimeline beats).
  final double t;

  /// Seconds, for the lit device's own motion.
  final double time;
  final CelebrationArt art;
  final DeviceKind style;
  final Color colour;

  /// Lamp light colour.
  final Color warm;

  /// Where the device stands: centred a little above the platform top.
  Offset get centre => frame.at(0.5, SceneFixtures.labPlatform.dy - 0.09);
  double get extent => frame.w(extentFraction);

  @override
  void paint(Canvas canvas, Size size) {
    final charge = CelebrationTimeline.charge(t);
    final lit = CelebrationTimeline.lit(t);
    final flash = CelebrationTimeline.flash(t);
    _lamp(canvas, lit);
    _beams(canvas, charge, lit);
    _ring(canvas, charge, lit);
    if (lit > 0) _activation(canvas, lit);
    _device(canvas, lit);
    if (flash > 0) _burst(canvas, flash, CelebrationTimeline.burst(t));
  }

  void _lamp(Canvas canvas, double lit) {
    if (lit <= 0) return;
    final top = frame.point(SceneFixtures.labLamp);
    final half = frame.w(SceneFixtures.labLampWidth) / 2;
    final floor = frame.at(0.5, SceneFixtures.labPlatform.dy + 0.03);
    final cone = Path()
      ..moveTo(top.dx - half * 0.35, top.dy)
      ..lineTo(top.dx + half * 0.35, top.dy)
      ..lineTo(floor.dx + half * 1.1, floor.dy)
      ..lineTo(floor.dx - half * 1.1, floor.dy)
      ..close();
    canvas.drawPath(
      cone,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            colour.withValues(alpha: 0.28 * lit),
            colour.withValues(alpha: 0.04 * lit),
          ],
        ).createShader(cone.getBounds()),
    );
  }

  void _beams(Canvas canvas, double charge, double lit) {
    if (charge <= 0) return;
    final pad = frame.point(SceneFixtures.labPlatform);
    for (final s in SceneFixtures.labSockets) {
      final from = frame.point(s);
      final to = Offset(
        pad.dx + (from.dx < pad.dx ? -1 : 1) * frame.w(0.08),
        pad.dy + frame.w(0.02),
      );
      final ctrl = Offset((from.dx + to.dx) / 2, from.dy + frame.w(0.05));
      final path = Path()
        ..moveTo(from.dx, from.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, to.dx, to.dy);
      final metric = path.computeMetrics().first;
      final head = metric.length * charge;
      final run = metric.extractPath(0, head);
      final glow = 1 - lit * 0.6;
      canvas
        ..drawPath(
          run,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = frame.w(0.022)
            ..color = colour.withValues(alpha: 0.3 * glow)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, frame.w(0.012)),
        )
        ..drawPath(
          run,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = frame.w(0.006)
            ..color = colour.withValues(alpha: 0.9 * glow),
        );
      if (charge < 1) {
        final tip = metric.getTangentForOffset(head)?.position;
        if (tip != null) {
          canvas.drawCircle(
            tip,
            frame.w(0.018),
            Paint()
              ..color = colour
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, frame.w(0.01)),
          );
        }
      }
    }
  }

  void _ring(Canvas canvas, double charge, double lit) {
    final pad = frame.point(SceneFixtures.labPlatform);
    final w = frame.w(SceneFixtures.labPlatformWidth);
    final rect = Rect.fromCenter(center: pad, width: w * 0.92, height: w * 0.3);
    final a = 0.25 * charge + 0.55 * lit;
    if (a <= 0) return;
    canvas
      ..drawOval(
        rect,
        Paint()
          ..color = colour.withValues(alpha: 0.35 * a)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.06),
      )
      ..drawOval(
        rect.deflate(w * 0.04),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.012
          ..color = colour.withValues(alpha: 0.8 * a),
      );
  }

  void _device(Canvas canvas, double lit) {
    final s = since;
    var dx = 0.0;
    var dy = 0.0;
    var scale = 1.0;
    if (lit > 0) {
      switch (style) {
        case DeviceKind.robot:
          // Wakes with a stretch, then hops now and then.
          if (s < 0.5) scale += 0.08 * math.sin(math.pi * s / 0.5);
          if (s > 0.8) {
            dy = -math.max(0, math.sin((s - 0.8) * 3.2)) * extent * 0.12;
          }
        case DeviceKind.fan:
          // A fine hum once at speed.
          final hum = math.min(1.0, s / 1.2);
          dx = math.sin(time * 70) * extent * 0.008 * hum;
        case DeviceKind.lamp || DeviceKind.battery:
          break;
      }
    }
    canvas
      ..save()
      ..translate(centre.dx + dx, centre.dy + dy)
      ..scale(scale);
    art(canvas, extent, lit, time);
    canvas.restore();
  }

  /// The device's own sign of life, behind and around it.
  void _activation(Canvas canvas, double lit) {
    final c = centre;
    final r = extent;
    switch (style) {
      case DeviceKind.lamp:
        canvas.drawCircle(
          c,
          r * (1.6 + 0.08 * math.sin(time * 1.6)),
          Paint()
            ..shader = RadialGradient(
              colors: [
                warm.withValues(alpha: 0.45 * lit),
                warm.withValues(alpha: 0),
              ],
            ).createShader(Rect.fromCircle(center: c, radius: r * 1.7)),
        );
      case DeviceKind.fan:
        _fan(canvas, c, r, lit);
      case DeviceKind.robot:
        final sweep = math.sin(time * 1.4) * 0.5;
        final beam = Path()
          ..moveTo(c.dx, c.dy - r * 0.2)
          ..lineTo(c.dx + r * 2.2 * math.sin(sweep - 0.18), c.dy + r * 1.3)
          ..lineTo(c.dx + r * 2.2 * math.sin(sweep + 0.18), c.dy + r * 1.3)
          ..close();
        canvas.drawPath(
          beam,
          Paint()..color = colour.withValues(alpha: 0.16 * lit),
        );
      case DeviceKind.battery:
        _charge(canvas, c, r, lit);
    }
  }

  /// Seconds since the device switched on (the reveal is 2.6 s long).
  double get since => math.max(0, time - CelebrationTimeline.ignite * 2.6);

  /// Fans spin up: blurred blade sweeps whose speed eases in over 1.2 s,
  /// then hold, with air pushed outwards.
  void _fan(Canvas canvas, Offset c, double r, double lit) {
    const spinUp = 1.2;
    const top = 9.0; // rad/s at full speed
    final s = since;
    final angle = s < spinUp
        ? top * s * s / (2 * spinUp)
        : top * (spinUp / 2 + (s - spinUp));
    final speed = math.min(1.0, s / spinUp);
    final blur = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * 0.22
      ..color = colour.withValues(alpha: 0.16 * lit * speed);
    for (var i = 0; i < 3; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * 0.55),
        angle + i * math.pi * 2 / 3,
        0.9 * speed + 0.2,
        false,
        blur,
      );
    }
    final air = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * 0.05;
    for (var i = 0; i < 3; i++) {
      final k = (s * 0.6 * (0.5 + speed) + i / 3) % 1;
      final rad = r * (1.15 + 0.7 * k);
      air.color = colour.withValues(alpha: 0.5 * lit * speed * (1 - k));
      for (final side in [0.0, math.pi]) {
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: rad),
          -math.pi * 0.25 + i * 0.3 + side,
          0.9,
          false,
          air,
        );
      }
    }
  }

  /// Cells and generators charge to full over 1.4 s, then breathe down
  /// and back up (discharge and recharge), shown as a ring that fills.
  void _charge(Canvas canvas, Offset c, double r, double lit) {
    final s = since;
    final level = s < 1.4
        ? Curves.easeOut.transform(s / 1.4)
        : 0.8 + 0.2 * math.cos((s - 1.4) * 1.3);
    final rect = Rect.fromCircle(center: c, radius: r * 1.5);
    canvas
      ..drawArc(
        rect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.07
          ..color = colour.withValues(alpha: 0.15 * lit),
      )
      ..drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * level,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.07
          ..color = colour.withValues(alpha: 0.75 * lit),
      );
  }

  void _burst(Canvas canvas, double flash, double burst) {
    canvas
      ..drawCircle(
        centre,
        extent * 2.2,
        Paint()
          ..shader = RadialGradient(
            colors: [
              colour.withValues(alpha: 0.5 * flash),
              colour.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: centre, radius: extent * 2.2)),
      )
      ..drawCircle(
        centre,
        extent * (1 + 1.6 * burst),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = extent * 0.06 * (1 - burst)
          ..color = colour.withValues(alpha: 0.8 * (1 - burst)),
      );
  }

  @override
  bool shouldRepaint(DiscoveryLabPainter old) =>
      old.t != t || old.time != time || old.frame.image != frame.image;
}
