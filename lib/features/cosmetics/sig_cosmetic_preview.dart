import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/cosmetic_looks.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/cosmetics/cosmetic_catalog.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/shared/signature/sig_frame_ring.dart';
import 'package:snap_circuit/shared/signature/sig_victory_burst.dart';

/// A live preview of one cosmetic (Phase 17.9): the real look drawn with
/// the same colours the game uses, never a placeholder. [t] is a running
/// clock in seconds (frames turn, energy flows, the burst loops).
class SigCosmeticPreview extends StatelessWidget {
  const SigCosmeticPreview({
    required this.palette,
    required this.item,
    required this.t,
    this.dim = false,
    super.key,
  });

  final SignaturePalette palette;
  final CosmeticItem item;
  final double t;

  /// Locked items are shown muted.
  final bool dim;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Opacity(
      opacity: dim ? 0.55 : 1,
      child: CustomPaint(
        painter: _PreviewPainter(palette, item, t),
        child: const SizedBox.expand(),
      ),
    ),
  );
}

class _PreviewPainter extends CustomPainter {
  _PreviewPainter(this.base, this.item, this.t);

  final SignaturePalette base;
  final CosmeticItem item;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    switch (item.category) {
      case CosmeticCategory.frame:
        _frame(canvas, size);
      case CosmeticCategory.victory:
        _victory(canvas, size);
      case CosmeticCategory.board:
        _board(canvas, size, CosmeticLooks.board(base, item.id));
      case CosmeticCategory.palette:
        _board(canvas, size, CosmeticLooks.energy(base, item.id));
      case CosmeticCategory.world:
        final p = CosmeticLooks.world(base, item.id);
        _board(canvas, size, p, inset: 0.24);
        if (item.device case final device?) _emblem(canvas, size, p, device);
    }
  }

  void _frame(Canvas canvas, Size size) {
    final look = CosmeticLooks.frame(item.id);
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.36;
    SigDeviceArt.draw(
      canvas,
      c,
      r * 0.62,
      SigDeviceState(
        device: DeviceModel.source,
        channel: 0,
        lit: 1,
        time: t,
        badge: false,
      ),
      base,
    );
    if (look != null) paintFrameRing(canvas, c, r, look, spin: t * 0.4);
  }

  void _victory(Canvas canvas, Size size) {
    final (style, colours) = CosmeticLooks.victory(item.id, base);
    final k = (t % 1.6) / 1.6;
    SigVictoryBurst(
      k: k,
      accent: base.energyOf(0),
      prestige: LevelPrestige.normal,
      style: style,
      colours: colours,
      centreY: 0.5,
    ).paint(canvas, size);
  }

  /// A 3 × 3 board: two powered rows (channels 0 and 1) and idle tiles.
  void _board(
    Canvas canvas,
    Size size,
    SignaturePalette p, {
    double inset = 0.1,
  }) {
    final side = size.shortestSide * (1 - inset * 2);
    final tray = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: side,
      height: side,
    );
    final radius = Radius.circular(side * 0.1);
    canvas.drawRRect(
      RRect.fromRectAndRadius(tray, radius),
      Paint()..color = p.tray,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(tray, radius),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.035
        ..color = p.trayRim,
    );
    final pad = side * 0.08;
    final cell = (side - pad * 2) / 3;
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 3; c++) {
        final channel = switch (r) {
          1 => 0,
          2 => 1,
          _ => null,
        };
        final rect = Rect.fromLTWH(
          tray.left + pad + c * cell,
          tray.top + pad + r * cell,
          cell,
          cell,
        ).deflate(cell * 0.05);
        _tile(canvas, rect, p, channel, c);
      }
    }
  }

  void _tile(Canvas canvas, Rect rect, SignaturePalette p, int? ch, int c) {
    final rr = RRect.fromRectAndRadius(
      rect,
      Radius.circular(rect.width * 0.12),
    );
    canvas.drawRRect(
      rr.shift(Offset(0, rect.height * 0.05)),
      Paint()..color = p.tileWall,
    );
    canvas.drawRRect(
      rr,
      Paint()..color = ch == null ? p.tileFace : p.energyBodyOf(ch),
    );
    final y = rect.center.dy;
    final from = Offset(rect.left, y);
    final to = Offset(rect.right, y);
    if (ch == null) {
      final path = Path()
        ..moveTo(rect.center.dx, rect.top)
        ..lineTo(rect.center.dx, rect.center.dy)
        ..lineTo(rect.right, rect.center.dy);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = rect.width * 0.09
          ..color = p.inlay,
      );
      return;
    }
    Paint line(double w, Color colour) => Paint()
      ..strokeWidth = rect.width * w
      ..color = colour;
    canvas.drawLine(from, to, line(0.24, p.casing));
    canvas.drawLine(from, to, line(0.15, p.energyOf(ch)));
    canvas.drawLine(from, to, line(0.05, p.core));
    // A travelling pulse shows the energy moving.
    final k = (t * 0.9 + c / 3 + ch * 0.5) % 1;
    canvas.drawCircle(
      Offset(rect.left + rect.width * k, y),
      rect.width * 0.1,
      Paint()..color = p.core.withValues(alpha: math.sin(k * math.pi)),
    );
  }

  void _emblem(
    Canvas canvas,
    Size size,
    SignaturePalette p,
    DeviceModel device,
  ) {
    SigDeviceArt.draw(
      canvas,
      Offset(size.width * 0.82, size.height * 0.8),
      size.shortestSide * 0.16,
      SigDeviceState(device: device, channel: 0, lit: 1, time: t, badge: false),
      p,
    );
  }

  @override
  bool shouldRepaint(_PreviewPainter old) =>
      old.t != t || old.item != item || old.base != base;
}
