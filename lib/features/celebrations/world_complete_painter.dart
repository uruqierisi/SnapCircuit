import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/rendering.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/celebrations/celebration_timeline.dart';
import 'package:snap_circuit/features/celebrations/milestone_sequence.dart';

/// The World Complete centrepiece (Phase 18D). The completed world's
/// island rises dark into the frame; light spreads over it from its
/// reactor behind an energy ring (a lighting mask on the real art, never
/// a warp of the image); the reactor bursts, the world crest (the trophy
/// art) arrives over the island, and the next world's island glides in
/// with a link of current, unless this was the final world.
class WorldCompletePainter extends CustomPainter {
  WorldCompletePainter({
    required this.palette,
    required this.t,
    required this.time,
    this.island,
    this.next,
    this.crest,
    this.still = false,
  });

  final SignaturePalette palette;
  final double t;
  final double time;
  final ui.Image? island;

  /// The next world's island; null after the final world.
  final ui.Image? next;
  final ui.Image? crest;
  final bool still;

  /// Unpowered island: the art darkened and cooled (a colour matrix on the
  /// real pixels, so the detail stays readable).
  static const ColorFilter unpowered = ColorFilter.matrix([
    0.26, 0, 0, 0, 6, //
    0, 0.3, 0, 0, 12,
    0, 0, 0.42, 0, 28,
    0, 0, 0, 1, 0,
  ]);

  /// Island placement on a [size] stage (before the camera push).
  static Rect islandRect(Size size, {bool hasNext = true}) {
    final w = math.min(
      size.width * 0.84,
      size.height * (hasNext ? 0.62 : 0.72),
    );
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height * (hasNext ? 0.47 : 0.54)),
      width: w,
      height: w,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final img = island;
    final hasNext = next != null;
    final base = islandRect(size, hasNext: hasNext);
    final enter = MilestoneSequence.islandIn(t);
    final zoom = MilestoneSequence.zoom(t);
    final float = still ? 0.0 : math.sin(time * 0.9) * base.height * 0.012;
    final r = Rect.fromCenter(
      center: base.center.translate(
        0,
        (1 - enter) * base.height * 0.12 + float,
      ),
      width: base.width * zoom,
      height: base.height * zoom,
    );
    _rays(canvas, r);
    if (img != null) _islandArt(canvas, img, r, enter);
    _flash(canvas, r);
    _next(canvas, size, r);
    _crest(canvas, r);
  }

  void _islandArt(Canvas c, ui.Image img, Rect r, double enter) {
    final src = Rect.fromLTWH(
      0,
      0,
      img.width.toDouble(),
      img.height.toDouble(),
    );
    final alpha = palette.text.withValues(alpha: enter);
    c.drawImageRect(
      img,
      src,
      r,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..colorFilter = unpowered
        ..color = alpha,
    );
    final k = MilestoneSequence.spread(t);
    if (k <= 0) return;
    // Light spreads from the reactor (the island's heart) to its rim.
    final heart = r.center.translate(0, -r.height * 0.04);
    final reach = r.width * 0.75 * Curves.easeInOut.transform(k);
    // A feathered mask: the light fades in over the last fifth of its
    // reach, so the front reads as energy, not a lens.
    final mask = Rect.fromCircle(center: heart, radius: reach);
    c
      ..saveLayer(r, Paint())
      ..drawImageRect(
        img,
        src,
        r,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = alpha,
      )
      ..drawRect(
        r,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.radial(
            heart,
            mask.width / 2,
            [palette.text, palette.text, palette.text.withValues(alpha: 0)],
            const [0, 0.8, 1],
          ),
      )
      ..restore();
    if (k < 1) {
      final energy = palette.energyOf(0);
      c
        ..drawCircle(
          heart,
          reach,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r.width * 0.02
            ..color = energy.withValues(alpha: 0.25 * (1 - k)),
        )
        ..drawCircle(
          heart,
          reach,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r.width * 0.005
            ..color = palette.core.withValues(alpha: 0.5 * (1 - k)),
        );
    }
  }

  /// Slow gold rays behind the island once its reactor has fired.
  void _rays(Canvas c, Rect r) {
    final k = CelebrationTimeline.lit(t);
    if (k <= 0) return;
    final centre = r.center;
    final turn = still ? 0.0 : time * 0.12;
    final gold = palette.gold;
    for (var i = 0; i < 14; i++) {
      final a = turn + i * math.pi / 7;
      const spread = math.pi / 30;
      final inner = r.width * 0.3;
      final outer = r.width * (0.72 + 0.06 * (i % 3));
      final path = Path()
        ..moveTo(
          centre.dx + math.cos(a - spread) * inner,
          centre.dy + math.sin(a - spread) * inner,
        )
        ..lineTo(
          centre.dx + math.cos(a) * outer,
          centre.dy + math.sin(a) * outer,
        )
        ..lineTo(
          centre.dx + math.cos(a + spread) * inner,
          centre.dy + math.sin(a + spread) * inner,
        )
        ..close();
      c.drawPath(
        path,
        Paint()
          ..shader = ui.Gradient.radial(centre, outer, [
            gold.withValues(alpha: 0.3 * k),
            gold.withValues(alpha: 0),
          ]),
      );
    }
  }

  void _flash(Canvas c, Rect r) {
    final f = CelebrationTimeline.flash(t);
    if (f <= 0) return;
    final heart = r.center.translate(0, -r.height * 0.04);
    final radius = r.width * (0.3 + 0.5 * CelebrationTimeline.burst(t));
    c.drawCircle(
      heart,
      radius,
      Paint()
        ..shader = ui.Gradient.radial(
          heart,
          radius,
          [
            palette.core.withValues(alpha: 0.9 * f),
            palette.gold.withValues(alpha: 0.4 * f),
            palette.gold.withValues(alpha: 0),
          ],
          const [0, 0.45, 1],
        ),
    );
  }

  void _crest(Canvas c, Rect r) {
    final img = crest;
    final k = MilestoneSequence.crest(t);
    if (img == null || k <= 0) return;
    final pop = Curves.easeOutBack.transform(k);
    // Above the island's skyline, not over its buildings.
    final edge = r.width * 0.3 * pop;
    final at = Offset(r.center.dx, r.top - r.width * 0.06);
    final dst = Rect.fromCenter(center: at, width: edge, height: edge);
    c
      ..drawCircle(
        at,
        edge * 0.62,
        Paint()
          ..shader = ui.Gradient.radial(at, edge * 0.62, [
            palette.gold.withValues(alpha: 0.45 * k),
            palette.gold.withValues(alpha: 0),
          ]),
      )
      ..drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        dst,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = palette.text.withValues(alpha: k.clamp(0.0, 1.0)),
      );
  }

  /// The next world: a smaller island at the lower right, joined to this
  /// one by a dashed link of current.
  void _next(Canvas c, Size size, Rect main) {
    final img = next;
    final k = MilestoneSequence.next(t);
    if (img == null || k <= 0) return;
    final w = main.width * 0.42;
    final home = Offset(size.width - w * 0.62, size.height - w * 0.55);
    final at = Offset.lerp(home.translate(w * 0.8, 0), home, k) ?? home;
    final dst = Rect.fromCenter(center: at, width: w, height: w);
    final from = main.center.translate(main.width * 0.2, main.height * 0.32);
    final energy = palette.energyOf(0);
    const dashes = 9;
    for (var i = 0; i < dashes; i++) {
      final a = i / dashes;
      final b = (i + 0.55) / dashes;
      if (a > k) break;
      final shift = still ? 0.0 : (time * 0.8) % (1 / dashes);
      c.drawLine(
        Offset.lerp(from, at, (a + shift).clamp(0, 1)) ?? from,
        Offset.lerp(from, at, (b + shift).clamp(0, 1)) ?? at,
        Paint()
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = energy.withValues(alpha: 0.85 * k),
      );
    }
    c.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      dst,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..colorFilter = unpowered
        ..color = palette.text.withValues(alpha: k),
    );
  }

  @override
  bool shouldRepaint(WorldCompletePainter old) =>
      old.t != t ||
      old.time != time ||
      old.island != island ||
      old.next != next ||
      old.crest != crest ||
      old.palette != palette;
}
