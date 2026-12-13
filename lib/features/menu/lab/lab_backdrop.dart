import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:snap_circuit/app/theme/concepts/lab_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/menu/lab/lab_layout.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';

/// The still part of the laboratory: the hall, the window onto the city,
/// the floor and the display cabinets with the player's devices. It only
/// repaints when the size, theme or progress changes.
class LabBackdropPainter extends CustomPainter {
  LabBackdropPainter({
    required this.lab,
    required this.sig,
    required this.progress,
  });

  final LabPalette lab;
  final SignaturePalette sig;
  final LabProgress progress;

  @override
  void paint(Canvas canvas, Size size) {
    final l = LabLayout(size);
    _wall(canvas, l);
    _window(canvas, l);
    _floor(canvas, l);
    _wallPipe(canvas, l);
    _cabinet(canvas, l, l.leftCabinet);
    _cabinet(canvas, l, l.rightCabinet);
    _devices(canvas, l);
  }

  void _wall(Canvas canvas, LabLayout l) {
    final wall = Offset.zero & Size(l.w, l.horizon);
    canvas.drawRect(
      wall,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [lab.wallTop, lab.wallBottom],
        ).createShader(wall),
    );
    // Cladding panels, the size of circuit tiles, with dark seams.
    final panel = l.u * 1.7;
    final seam = Paint()
      ..color = lab.wallSeam
      ..strokeWidth = l.u * 0.06;
    final face = Paint()..color = lab.wallPanel;
    for (var y = 0.0; y < l.horizon; y += panel) {
      for (var x = -panel / 2; x < l.w; x += panel) {
        final r = Rect.fromLTWH(x, y, panel, panel).deflate(l.u * 0.08);
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, Radius.circular(l.u * 0.18)),
          face,
        );
        // A chamfered inlay, echoing the tiles in the app icon.
        final inlay = Path()
          ..moveTo(r.left + r.width * 0.18, r.top + r.height * 0.2)
          ..lineTo(r.left + r.width * 0.5, r.top + r.height * 0.2)
          ..lineTo(r.left + r.width * 0.62, r.top + r.height * 0.32);
        canvas.drawPath(
          inlay,
          Paint()
            ..color = lab.wallSeam.withValues(alpha: 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = l.u * 0.05,
        );
      }
      canvas.drawLine(Offset(0, y), Offset(l.w, y), seam);
    }
  }

  void _window(Canvas canvas, LabLayout l) {
    final win = l.window;
    final arch = RRect.fromRectAndCorners(
      win,
      topLeft: Radius.circular(win.width * 0.5),
      topRight: Radius.circular(win.width * 0.5),
      bottomLeft: Radius.circular(l.u * 0.3),
      bottomRight: Radius.circular(l.u * 0.3),
    );
    // Frame.
    canvas.drawRRect(arch.inflate(l.u * 0.32), Paint()..color = lab.frame);
    canvas.drawRRect(
      arch.inflate(l.u * 0.32),
      Paint()
        ..color = lab.frameLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = l.u * 0.07,
    );
    canvas
      ..save()
      ..clipRRect(arch);
    canvas.drawRect(
      win,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [lab.skyTop, lab.skyBottom],
        ).createShader(win),
    );
    _stars(canvas, l, win);
    _city(canvas, l, win);
    // Mullions.
    final bar = Paint()
      ..color = lab.frame
      ..strokeWidth = l.u * 0.16;
    canvas
      ..drawLine(win.topCenter, win.bottomCenter, bar)
      ..drawLine(
        Offset(win.left, win.top + win.height * 0.55),
        Offset(win.right, win.top + win.height * 0.55),
        bar,
      );
    // A soft reflection across the glass.
    canvas
      ..drawPath(
        Path()
          ..moveTo(win.left + win.width * 0.08, win.bottom)
          ..lineTo(win.left + win.width * 0.3, win.top)
          ..lineTo(win.left + win.width * 0.38, win.top)
          ..lineTo(win.left + win.width * 0.16, win.bottom)
          ..close(),
        Paint()..color = lab.glass.withValues(alpha: 0.12),
      )
      ..restore();
  }

  void _stars(Canvas canvas, LabLayout l, Rect win) {
    if (lab.star.a == 0) return;
    final dot = Paint()..color = lab.star;
    for (var i = 0; i < 40; i++) {
      final p = Offset(
        win.left + labNoise(i) * win.width,
        win.top + labNoise(i + 97) * win.height * 0.6,
      );
      canvas.drawCircle(p, l.u * (0.03 + 0.05 * labNoise(i + 13)), dot);
    }
  }

  void _city(Canvas canvas, LabLayout l, Rect win) {
    final ground = win.bottom;
    final body = Paint()..color = lab.skyline;
    final lit = Paint()..color = lab.skylineLit;
    var x = win.left - l.u * 0.3;
    var i = 0;
    while (x < win.right) {
      final bw = l.u * (0.7 + 0.8 * labNoise(i + 300));
      final bh = win.height * (0.18 + 0.34 * labNoise(i + 400));
      final b = Rect.fromLTWH(x, ground - bh, bw, bh);
      canvas.drawRect(b, body);
      if (labNoise(i + 500) > 0.6) {
        // A rooftop mast with a beacon.
        canvas
          ..drawLine(
            b.topCenter,
            b.topCenter.translate(0, -l.u * 0.5),
            Paint()
              ..color = lab.skyline
              ..strokeWidth = l.u * 0.06,
          )
          ..drawCircle(b.topCenter.translate(0, -l.u * 0.5), l.u * 0.07, lit);
      }
      // Windows light up as sectors are restored.
      final pane = l.u * 0.12;
      for (
        var wy = b.top + pane * 1.5;
        wy < b.bottom - pane;
        wy += pane * 2.2
      ) {
        for (var wx = b.left + pane; wx < b.right - pane; wx += pane * 2.2) {
          final k = labNoise((wx * 7 + wy * 13).round());
          if (k < progress.cityLight) {
            canvas.drawRect(Rect.fromLTWH(wx, wy, pane, pane), lit);
          }
        }
      }
      x += bw + l.u * 0.08;
      i++;
    }
  }

  void _floor(Canvas canvas, LabLayout l) {
    final floor = Rect.fromLTRB(0, l.horizon, l.w, l.h);
    canvas.drawRect(
      floor,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [lab.floorFar, lab.floorNear],
        ).createShader(floor),
    );
    // A perspective grid of floor plates.
    final line = Paint()
      ..color = lab.floorLine.withValues(alpha: 0.55)
      ..strokeWidth = l.u * 0.04;
    final vanish = Offset(l.w / 2, l.horizon - l.h * 0.3);
    for (var i = -8; i <= 8; i++) {
      final bottom = Offset(l.w / 2 + i * l.w * 0.16, l.h);
      final t = (l.horizon - vanish.dy) / (bottom.dy - vanish.dy);
      canvas.drawLine(Offset.lerp(vanish, bottom, t) ?? bottom, bottom, line);
    }
    for (var k = 1; k < 9; k++) {
      final y = l.horizon + (l.h - l.horizon) * math.pow(k / 8, 1.8);
      canvas.drawLine(Offset(0, y), Offset(l.w, y), line);
    }
    // The skirting where the wall meets the floor.
    canvas.drawRect(
      Rect.fromLTWH(0, l.horizon - l.u * 0.18, l.w, l.u * 0.22),
      Paint()..color = lab.frame,
    );
  }

  void _wallPipe(Canvas canvas, LabLayout l) {
    final y = l.horizon - l.u * 0.75;
    final pipe = Rect.fromLTWH(0, y - l.u * 0.2, l.w, l.u * 0.4);
    canvas.drawRect(
      pipe,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [lab.metalLight, lab.metal, lab.metalDark],
        ).createShader(pipe),
    );
    final clamp = Paint()..color = lab.metalDark;
    for (var x = l.u * 0.6; x < l.w; x += l.u * 2.4) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(x, y),
          width: l.u * 0.22,
          height: l.u * 0.56,
        ),
        clamp,
      );
    }
  }

  void _cabinet(Canvas canvas, LabLayout l, Rect cab) {
    final body = RRect.fromRectAndRadius(cab, Radius.circular(l.u * 0.3));
    canvas
      ..drawRRect(body.inflate(l.u * 0.12), Paint()..color = lab.frame)
      ..drawRRect(
        body,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [lab.wallSeam, lab.frame],
          ).createShader(cab),
      );
    // Shelves.
    final shelf = Paint()..color = lab.metal;
    for (var row = 1; row <= 5; row++) {
      final y = cab.top + cab.height / 5 * row - l.u * 0.08;
      canvas.drawRect(
        Rect.fromLTWH(
          cab.left + l.u * 0.1,
          y,
          cab.width - l.u * 0.2,
          l.u * 0.1,
        ),
        shelf,
      );
    }
    // Glass front.
    canvas.drawRRect(
      body,
      Paint()
        ..color = lab.glass.withValues(alpha: 0.08)
        ..style = PaintingStyle.fill,
    );
    canvas.drawRRect(
      body,
      Paint()
        ..color = lab.frameLight.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = l.u * 0.05,
    );
  }

  void _devices(Canvas canvas, LabLayout l) {
    final devices = DeviceModel.collectable;
    for (var i = 0; i < devices.length && i < 10; i++) {
      final at = l.slot(i);
      final owned = i < progress.collected.length && progress.collected[i];
      if (owned) {
        canvas.drawCircle(
          at,
          l.slotExtent * 1.6,
          Paint()
            ..shader =
                RadialGradient(
                  colors: [
                    sig.energyOf(i).withValues(alpha: 0.45 * lab.glowStrength),
                    sig.energyOf(i).withValues(alpha: 0),
                  ],
                ).createShader(
                  Rect.fromCircle(center: at, radius: l.slotExtent * 1.6),
                ),
        );
      }
      SigDeviceArt.draw(
        canvas,
        at,
        l.slotExtent,
        SigDeviceState(
          device: devices[i],
          channel: i,
          lit: owned ? 1 : 0,
          badge: false,
        ),
        sig,
      );
      if (!owned) {
        // Not yet earned: a dim silhouette behind smoked glass.
        canvas.drawCircle(
          at,
          l.slotExtent * 1.25,
          Paint()..color = lab.frame.withValues(alpha: 0.55),
        );
      }
    }
  }

  @override
  bool shouldRepaint(LabBackdropPainter old) =>
      old.lab != lab || old.sig != sig || old.progress != progress;
}
