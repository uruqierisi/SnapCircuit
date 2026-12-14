import 'dart:math' as math;

import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/celebrations/celebration_timeline.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// Draws the celebrated art centred at the origin, [extent] half its box,
/// switched on by [lit] (0…1), animated by [time] seconds.
typedef CelebrationArt = void Function(
  Canvas c,
  double extent,
  double lit,
  double time,
);

/// The real device artwork as celebration art.
CelebrationArt deviceArt(DeviceModel device, SignaturePalette p) =>
    (c, extent, lit, time) => SigDeviceArt.draw(
      c,
      Offset.zero,
      extent,
      SigDeviceState(
        device: device,
        channel: 0,
        lit: lit,
        since: lit > 0 ? time : null,
        time: time,
        badge: false,
        celebrate: lit >= 1,
      ),
      p,
    );

/// An illustration as celebration art (Phase 18.5): it switches on from
/// the unpowered grade to full colour with [lit] and breathes once lit.
/// Falls back to [fallback] until the illustration has loaded.
CelebrationArt imageArt(ui.Image? image, CelebrationArt fallback) {
  if (image == null) return fallback;
  return (c, extent, lit, time) {
    final src = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    final breathe = lit >= 1 ? 1 + 0.025 * math.sin(time * 2.4) : 1.0;
    final dst = Rect.fromCircle(
      center: Offset.zero,
      radius: extent * 1.35 * breathe,
    );
    final k = lit.clamp(0.0, 1.0);
    if (k < 1) {
      c.drawImageRect(
        image,
        src,
        dst,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = const ColorFilter.matrix(ArtTones.unpowered),
      );
    }
    if (k > 0) {
      c.drawImageRect(
        image,
        src,
        dst,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Color.fromRGBO(0, 0, 0, k),
      );
    }
  };
}

/// The reveal stage (Phase 11.5): rings, a charge of energy arcs running
/// in, an ignition flash, a spark burst and slow rays around the art.
class CelebrationRevealPainter extends CustomPainter {
  CelebrationRevealPainter({
    required this.palette,
    required this.t,
    required this.time,
    required this.art,
  });

  final SignaturePalette palette;

  /// Reveal progress 0…1 ([CelebrationTimeline]).
  final double t;

  /// Seconds since the reveal began (art animation, ray drift).
  final double time;
  final CelebrationArt art;

  static const int _arcs = 6;
  static const int _sparks = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final centre = size.center(Offset.zero);
    final r = size.shortestSide * 0.46;
    final lit = CelebrationTimeline.lit(t);
    final energy = p.energyOf(0);
    canvas
      ..save()
      ..translate(centre.dx, centre.dy);

    // Rings, brightening as the charge builds.
    final charge = CelebrationTimeline.charge(t);
    for (final (i, k) in const [1.0, 0.78, 0.56].indexed) {
      canvas.drawCircle(
        Offset.zero,
        r * k,
        Paint()
          ..color = energy.withValues(
            alpha: 0.08 + 0.05 * i + 0.1 * charge + 0.12 * lit,
          ),
      );
    }
    SigInk(canvas, p).glow(Offset.zero, r * 0.9, energy, 0.25 + 0.6 * lit);

    _rays(canvas, r, lit);
    _charge(canvas, r, charge, energy);
    art(canvas, r * 0.5, lit, time);
    _burst(canvas, r, energy);

    final flash = CelebrationTimeline.flash(t);
    if (flash > 0) {
      canvas.drawCircle(
        Offset.zero,
        r * (0.4 + 0.5 * flash),
        Paint()
          ..shader = RadialGradient(
            colors: [
              p.core.withValues(alpha: 0.9 * flash),
              energy.withValues(alpha: 0.4 * flash),
              energy.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
      );
    }
    canvas.restore();
  }

  void _rays(Canvas c, double r, double lit) {
    if (lit <= 0) return;
    final paint = Paint()
      ..color = palette.coin.withValues(alpha: lit)
      ..strokeWidth = r * 0.035
      ..strokeCap = StrokeCap.round;
    final drift = time * 0.12;
    for (var i = 0; i < 12; i++) {
      final a = drift + i * math.pi / 6;
      final d = Offset(math.cos(a), math.sin(a));
      final long = i.isEven ? 0.16 : 0.09;
      c.drawLine(d * r * 0.9, d * r * (0.9 + long * lit), paint);
    }
  }

  /// Arcs running in from the ring to the art, each a jagged bolt with a
  /// bright head.
  void _charge(Canvas c, double r, double k, Color energy) {
    if (k <= 0 || k >= 1) return;
    for (var i = 0; i < _arcs; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / _arcs;
      final dir = Offset(math.cos(a), math.sin(a));
      final side = Offset(-dir.dy, dir.dx);
      final from = r * 0.98;
      final to = from - (from - r * 0.42) * k;
      final path = Path()..moveTo(dir.dx * from, dir.dy * from);
      const steps = 5;
      for (var s = 1; s <= steps; s++) {
        final d = from + (to - from) * s / steps;
        final jag = (s.isEven ? 1 : -1) * r * 0.04 * (s < steps ? 1 : 0);
        final pt = dir * d + side * jag;
        path.lineTo(pt.dx, pt.dy);
      }
      c
        ..drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.05
            ..color = energy.withValues(alpha: 0.35)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.03),
        )
        ..drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.018
            ..strokeJoin = StrokeJoin.round
            ..color = SigInk.mix(energy, palette.core, 0.5),
        )
        ..drawCircle(dir * to, r * 0.035, Paint()..color = palette.core);
    }
  }

  /// Plus-shaped sparks flying out after ignition.
  void _burst(Canvas c, double r, Color energy) {
    final k = CelebrationTimeline.burst(t);
    if (k <= 0 || k >= 1) return;
    for (var i = 0; i < _sparks; i++) {
      final a = i * 2 * math.pi / _sparks + (i.isEven ? 0.12 : -0.08);
      final reach = r * (0.35 + (0.55 + 0.25 * (i % 3) / 2) * k);
      final at = Offset(math.cos(a), math.sin(a)) * reach;
      final s = r * 0.05 * (1 - k * 0.6);
      final paint = Paint()
        ..color = (i.isEven ? palette.coin : energy).withValues(alpha: 1 - k)
        ..strokeWidth = s * 0.45
        ..strokeCap = StrokeCap.round;
      c
        ..drawLine(at - Offset(s, 0), at + Offset(s, 0), paint)
        ..drawLine(at - Offset(0, s), at + Offset(0, s), paint);
    }
  }

  @override
  bool shouldRepaint(CelebrationRevealPainter old) =>
      old.t != t || old.time != time || old.palette != palette;
}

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
  });

  final SignaturePalette palette;
  final double t;
  final double time;
  final int sector;
  final int sectors;
  final DeviceModel featured;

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
      old.t != t || old.time != time || old.palette != palette;
}
