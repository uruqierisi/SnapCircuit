import 'dart:math' as math;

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
  });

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
  double get extent => frame.w(0.18);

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
    final hop = style == DeviceKind.robot && lit >= 1
        ? -math.max(0, math.sin(time * 3.2)) * extent * 0.12
        : 0.0;
    canvas
      ..save()
      ..translate(centre.dx, centre.dy + hop);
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
        final air = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.05
          ..color = colour.withValues(alpha: 0.5 * lit);
        for (var i = 0; i < 3; i++) {
          final k = (time * 0.6 + i / 3) % 1;
          final rad = r * (1.1 + 0.7 * k);
          final start = -math.pi * 0.25 + i * 0.3;
          canvas.drawArc(
            Rect.fromCircle(center: c, radius: rad),
            start,
            0.9,
            false,
            air..color = colour.withValues(alpha: 0.55 * lit * (1 - k)),
          );
          canvas.drawArc(
            Rect.fromCircle(center: c, radius: rad),
            start + math.pi,
            0.9,
            false,
            air,
          );
        }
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
        for (var i = 0; i < 3; i++) {
          final k = (time * 0.45 + i / 3) % 1;
          canvas.drawCircle(
            c,
            r * (1.05 + 0.75 * k),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = r * 0.04
              ..color = colour.withValues(alpha: 0.5 * lit * (1 - k)),
          );
        }
    }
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
