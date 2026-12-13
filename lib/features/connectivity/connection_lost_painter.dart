import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// The connection-lost illustration (D-067): the power source and a lamp
/// joined by a circuit trace with a break in it. Across the break a weak
/// spark tries to jump and fails; the lamp stays dark. With [still] the
/// spark is drawn once, frozen.
class ConnectionLostPainter extends CustomPainter {
  ConnectionLostPainter({
    required this.palette,
    required this.time,
    required this.still,
  });

  final SignaturePalette palette;

  /// Seconds since the overlay opened.
  final double time;
  final bool still;

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final w = size.width;
    final h = size.height;
    final y = h * 0.62;
    final device = math.min(h * 0.3, w * 0.13);
    final left = Offset(w * 0.16, y);
    final right = Offset(w * 0.84, y);
    final gapL = Offset(w * 0.44, y);
    final gapR = Offset(w * 0.56, y);
    final energy = p.energyOf(0);

    final groove = Paint()
      ..color = p.surfaceEdge
      ..strokeWidth = device * 0.36
      ..strokeCap = StrokeCap.round;
    final live = Paint()
      ..color = energy
      ..strokeWidth = device * 0.16
      ..strokeCap = StrokeCap.round;
    final dead = Paint()
      ..color = p.textMuted.withValues(alpha: 0.45)
      ..strokeWidth = device * 0.16
      ..strokeCap = StrokeCap.round;
    final top = y - h * 0.34;
    final traceL = Path()
      ..moveTo(left.dx, y)
      ..lineTo(left.dx, top)
      ..lineTo(gapL.dx - device * 0.6, top)
      ..lineTo(gapL.dx, y);
    final traceR = Path()
      ..moveTo(gapR.dx, y)
      ..lineTo(gapR.dx + device * 0.6, top)
      ..lineTo(right.dx, top)
      ..lineTo(right.dx, y);
    canvas
      ..drawPath(traceL, groove..style = PaintingStyle.stroke)
      ..drawPath(traceR, groove)
      ..drawPath(traceL, live..style = PaintingStyle.stroke)
      ..drawPath(traceR, dead..style = PaintingStyle.stroke);

    // The broken ends: a live terminal and a dead one.
    for (final (at, colour) in [(gapL, energy), (gapR, p.textMuted)]) {
      canvas
        ..drawCircle(at, device * 0.2, Paint()..color = p.surfaceEdge)
        ..drawCircle(at, device * 0.12, Paint()..color = colour);
    }
    _spark(canvas, gapL, gapR, device, energy);

    _device(canvas, left, device, DeviceModel.source, 1);
    _device(canvas, right, device, DeviceModel.lamp, 0);
  }

  /// A spark that reaches part of the way across the gap and dies,
  /// about twice a second.
  void _spark(Canvas c, Offset a, Offset b, double unit, Color energy) {
    final cycle = still ? 0.35 : (time * 1.8) % 1.0;
    if (cycle > 0.55) return;
    final reach = 0.35 + 0.4 * math.sin(cycle / 0.55 * math.pi);
    final seed = still ? 3 : (time * 14).floor();
    final rnd = math.Random(seed);
    final end = Offset.lerp(a, b, reach) ?? a;
    final path = Path()..moveTo(a.dx, a.dy);
    const steps = 4;
    for (var i = 1; i <= steps; i++) {
      final pt = Offset.lerp(a, end, i / steps) ?? end;
      final jag = i == steps ? 0.0 : (rnd.nextDouble() - 0.5) * unit * 0.5;
      path.lineTo(pt.dx, pt.dy + jag);
    }
    final fade = 1 - cycle / 0.55;
    SigInk(c, palette).glow(a, unit * 0.7, energy, 0.5 * fade);
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = palette.core.withValues(alpha: 0.4 + 0.6 * fade)
        ..strokeWidth = unit * 0.07
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _device(
    Canvas c,
    Offset at,
    double extent,
    DeviceModel device,
    double lit,
  ) => SigDeviceArt.draw(
    c,
    at,
    extent,
    SigDeviceState(
      device: device,
      channel: 0,
      lit: lit,
      since: null,
      time: still ? 0 : time,
      badge: false,
      celebrate: false,
    ),
    palette,
  );

  @override
  bool shouldRepaint(ConnectionLostPainter old) =>
      old.time != time || old.palette != palette || old.still != still;
}
