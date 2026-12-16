import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/celebrations/celebration_painters.dart';
import 'package:snap_circuit/features/celebrations/celebration_timeline.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// The campaign power network (Phase 11.5): every sector as a node on a
/// two-row circuit, restored sectors lit, the new one switching on as
/// current runs in from the previous node; it shows its milestone device.
class SectorNetworkPainter extends CustomPainter {
  SectorNetworkPainter({
    required this.palette,
    required this.t,
    required this.time,
    required this.sector,
    required this.sectors,
    required this.featured,
    this.world,
  }) : _ready =
           deviceRasters.of(featured) != null &&
           (world == null || worldRasters.of(world) != null);

  final SignaturePalette palette;
  final double t;
  final double time;
  final int sector;
  final int sectors;
  final DeviceModel featured;

  /// 0-based world whose illustrated island stands behind the network
  /// (Phase 18.11); null draws the network alone.
  final int? world;

  /// Whether the illustrations were loaded when this painter was made.
  final bool _ready;

  /// Node centres: a snake of two rows, left to right then back.
  static List<Offset> layout(Size size, int count) {
    final cols = (count / 2).ceil().clamp(1, 99);
    final dx = size.width / (cols + 0.4);
    final rows = [size.height * 0.3, size.height * 0.74];
    return [
      for (var i = 0; i < count; i++)
        Offset(
          dx * (0.7 + (i < cols ? i : (2 * cols - 1 - i))),
          rows[i < cols ? 0 : 1],
        ),
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final nodes = layout(size, sectors);
    final r = math.min(
      size.width / ((sectors / 2).ceil() * 3.2),
      size.height * 0.13,
    );
    final energy = p.energyOf(0);
    final charge = CelebrationTimeline.charge(t);
    final lit = CelebrationTimeline.lit(t);
    _island(canvas, size, lit);

    // Links.
    for (var i = 1; i < nodes.length; i++) {
      final a = nodes[i - 1];
      final b = nodes[i];
      final on = i < sector;
      final base = Paint()
        ..strokeWidth = r * 0.28
        ..strokeCap = StrokeCap.round
        ..color = on ? energy : p.surfaceEdge;
      canvas.drawLine(a, b, base);
      if (i == sector && charge > 0) {
        final head = Offset.lerp(a, b, charge)!;
        canvas
          ..drawLine(
            a,
            head,
            Paint()
              ..strokeWidth = r * 0.28
              ..strokeCap = StrokeCap.round
              ..color = energy,
          )
          ..drawCircle(head, r * 0.22, Paint()..color = p.core);
        SigInk(canvas, p).glow(head, r * 0.9, energy, 0.6 * (1 - lit));
      }
    }

    // Nodes.
    for (var i = 0; i < nodes.length; i++) {
      final c = nodes[i];
      if (i == sector) continue;
      final on = i < sector;
      canvas
        ..drawCircle(
          c,
          r,
          Paint()..color = on ? SigInk.mix(p.surface, energy, 0.25) : p.surface,
        )
        ..drawCircle(
          c,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.14
            ..color = on ? energy : p.surfaceEdge,
        );
      _number(canvas, c, r, i + 1, on ? p.text : p.textMuted);
    }

    // The new sector, larger, with its milestone device.
    final c = nodes[sector];
    final big = r * 1.7;
    SigInk(canvas, p).glow(c, big * 1.6, energy, 0.2 + 0.7 * lit);
    canvas
      ..drawCircle(
        c,
        big,
        Paint()..color = SigInk.mix(p.surfaceEdge, p.surface, lit),
      )
      ..drawCircle(
        c,
        big,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.2
          ..color = SigInk.mix(p.surfaceEdge, energy, lit),
      );
    canvas
      ..save()
      ..translate(c.dx, c.dy);
    deviceArt(featured, p)(canvas, big * 0.62, lit, time);
    canvas.restore();
    final flash = CelebrationTimeline.flash(t);
    if (flash > 0) {
      canvas.drawCircle(
        c,
        big * (1 + 0.6 * flash),
        Paint()..color = p.core.withValues(alpha: 0.55 * flash),
      );
    }
  }

  /// The world's island, faint behind the network, brightening as the
  /// new sector switches on.
  void _island(Canvas canvas, Size size, double lit) {
    final w = world;
    final image = w == null ? null : worldRasters.of(w);
    if (image == null) return;
    final side = math.min(size.width * 0.8, size.height * 1.25);
    final bob = math.sin(time * 1.4) * side * 0.012;
    final dst = Rect.fromCenter(
      center: size.center(Offset(0, bob)),
      width: side,
      height: side,
    );
    final src = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    final alpha = (palette.dark ? 0.14 : 0.18) + 0.12 * lit;
    canvas.drawImageRect(
      image,
      src,
      dst,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, alpha)
        ..colorFilter = palette.dark
            ? const ColorFilter.matrix(ArtTones.night)
            : null,
    );
  }

  void _number(Canvas c, Offset at, double r, int n, Color colour) {
    final tp = TextPainter(
      text: TextSpan(
        text: '$n',
        style: SigType.label.copyWith(color: colour, fontSize: r * 0.95),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, at - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(SectorNetworkPainter old) =>
      old.t != t ||
      old.time != time ||
      old.palette != palette ||
      old.world != world ||
      old._ready != _ready;
}
