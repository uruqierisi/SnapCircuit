import 'dart:math' as math;

import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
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
    this.grand = false,
  });

  final SignaturePalette palette;

  /// A world unlock (Phase 18.11): the art fills the ring, inside a gold
  /// halo with twice the rays, so a new world outranks a sector or a
  /// device.
  final bool grand;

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

    if (grand) _halo(canvas, r, lit);
    _rays(canvas, r, lit);
    _charge(canvas, r, charge, energy);
    art(canvas, r * (grand ? 0.74 : 0.5), lit, time);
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
    final count = grand ? 24 : 12;
    for (var i = 0; i < count; i++) {
      final a = drift + i * 2 * math.pi / count;
      final d = Offset(math.cos(a), math.sin(a));
      final long = (i.isEven ? 0.16 : 0.09) * (grand ? 1.4 : 1);
      c.drawLine(d * r * 0.9, d * r * (0.9 + long * lit), paint);
    }
  }

  /// A gold halo and ring behind a world's island.
  void _halo(Canvas c, double r, double lit) {
    if (lit <= 0) return;
    final gold = palette.coin;
    c
      ..drawCircle(
        Offset.zero,
        r * 1.02,
        Paint()
          ..shader = RadialGradient(
            colors: [
              gold.withValues(alpha: 0.4 * lit),
              gold.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
      )
      ..drawCircle(
        Offset.zero,
        r * 0.9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.03
          ..color = gold.withValues(alpha: 0.85 * lit),
      );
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
      old.t != t ||
      old.time != time ||
      old.palette != palette ||
      old.grand != grand ||
      old.art != art;
}
