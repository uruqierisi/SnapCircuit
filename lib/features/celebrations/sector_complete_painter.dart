import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/celebrations/celebration_timeline.dart';
import 'package:snap_circuit/features/celebrations/milestone_sequence.dart';

/// The Sector Complete centrepiece (Phase 18D, after the owner's sketch in
/// `design-references/milestone-celebrations/02-sector-unlock.png`): the
/// world's sectors stand as power modules joined by a rail over the
/// world's island. Energy enters from the left, each completed module
/// lights as it passes, the last one locks with a burst, and the current
/// runs on into the newly opened module, which switches on with the
/// device waiting there. Later sectors stay dark and locked.
class SectorCompletePainter extends CustomPainter {
  SectorCompletePainter({
    required this.palette,
    required this.t,
    required this.time,
    required this.sectors,
    required this.done,
    this.island,
    this.device,
  });

  final SignaturePalette palette;
  final double t;
  final double time;

  /// Sectors in the world, and how many are complete (the opened sector
  /// is index [done]).
  final int sectors;
  final int done;
  final ui.Image? island;
  final ui.Image? device;

  /// Module edge for [n] modules across a [size] stage; the opened module
  /// is [featured] times larger.
  static const double featured = 1.45;

  static double nodeSize(Size size, int n) =>
      math.min(84, math.min(size.width / (n + 1.9), size.height * 0.24));

  /// Module centres: a gentle arc, the middle ones a little higher.
  static List<Offset> nodes(Size size, int n) {
    final s = nodeSize(size, n);
    final margin = s * 0.85;
    final span = size.width - 2 * margin;
    final y = size.height * 0.5;
    return [
      for (var i = 0; i < n; i++)
        Offset(
          margin + (n == 1 ? span / 2 : span * i / (n - 1)),
          y - math.sin(math.pi * (n == 1 ? 0.5 : i / (n - 1))) * s * 0.55,
        ),
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final energy = p.energyOf(0);
    final pts = nodes(size, sectors);
    final s = nodeSize(size, sectors);
    _island(canvas, size);
    // Rails: dark under, energy over up to the front.
    final front = MilestoneSequence.front(t, done);
    for (var i = 0; i < sectors - 1; i++) {
      final a = pts[i];
      final b = pts[i + 1];
      canvas.drawLine(
        a,
        b,
        Paint()
          ..strokeWidth = s * 0.16
          ..strokeCap = StrokeCap.round
          ..color = p.surfaceEdge,
      );
      final k = (front - i).clamp(0.0, 1.0);
      if (k > 0) _current(canvas, a, Offset.lerp(a, b, k) ?? b, s, energy);
    }
    // The feed from the left edge into the first module.
    final entry = Offset(0, pts.first.dy);
    canvas.drawLine(
      entry,
      pts.first,
      Paint()
        ..strokeWidth = s * 0.16
        ..color = p.surfaceEdge,
    );
    final fed = ((front + MilestoneSequence.entry) / MilestoneSequence.entry)
        .clamp(0.0, 1.0);
    if (fed > 0) {
      _current(
        canvas,
        entry,
        Offset.lerp(entry, pts.first, fed) ?? pts.first,
        s,
        energy,
      );
    }
    for (var i = 0; i < sectors; i++) {
      _module(canvas, pts[i], i, s);
    }
    _burst(canvas, pts[math.max(0, done - 1)], s);
  }

  void _island(Canvas c, Size size) {
    final img = island;
    if (img == null) return;
    final w = math.min(size.width * 1.05, size.height * 1.15);
    final lit = MilestoneSequence.nodeLit(t, done, done);
    final dst = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.5),
      width: w,
      height: w * img.height / img.width,
    );
    c.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      dst,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = palette.text.withValues(alpha: 0.22 + 0.14 * lit),
    );
  }

  /// A lit rail from [a] to [b] with a bright head.
  void _current(Canvas c, Offset a, Offset b, double s, Color energy) {
    c
      ..drawLine(
        a,
        b,
        Paint()
          ..strokeWidth = s * 0.26
          ..strokeCap = StrokeCap.round
          ..color = energy.withValues(alpha: 0.28),
      )
      ..drawLine(
        a,
        b,
        Paint()
          ..strokeWidth = s * 0.1
          ..strokeCap = StrokeCap.round
          ..color = energy,
      )
      ..drawLine(
        a,
        b,
        Paint()
          ..strokeWidth = s * 0.035
          ..strokeCap = StrokeCap.round
          ..color = palette.core,
      );
  }

  void _module(Canvas c, Offset at, int i, double s) {
    final p = palette;
    final energy = p.energyOf(0);
    final opened = i == done;
    final lit = MilestoneSequence.nodeLit(t, i, done);
    final settle = opened ? MilestoneSequence.reveal(t) : 1.0;
    final edge = s * (opened ? featured * (0.9 + 0.1 * settle) : 1);
    final bob = opened && lit > 0 ? math.sin(time * 2.2) * s * 0.03 : 0.0;
    final r = Rect.fromCenter(
      center: at.translate(0, bob),
      width: edge,
      height: edge * (opened ? 1.12 : 1),
    );
    final rr = RRect.fromRectAndRadius(r, Radius.circular(edge * 0.2));
    if (lit > 0) {
      c.drawRRect(
        rr.inflate(edge * 0.1),
        Paint()
          ..color = energy.withValues(alpha: 0.22 * lit)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, edge * 0.12),
      );
    }
    c
      ..drawRRect(rr, Paint()..color = p.surface)
      ..drawRRect(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2, edge * 0.055)
          ..color = Color.lerp(p.surfaceEdge, energy, lit) ?? energy,
      );
    final screen = r.deflate(edge * 0.16);
    c.drawRRect(
      RRect.fromRectAndRadius(screen, Radius.circular(edge * 0.1)),
      Paint()..color = p.backgroundTop,
    );
    if (opened) {
      _device(c, screen, lit);
    } else if (i < done) {
      _bolt(c, screen, p.gold.withValues(alpha: 0.35 + 0.65 * lit));
    } else {
      _lock(c, screen, p.textMuted);
    }
    if (i == done - 1) _lockRing(c, rr, edge);
  }

  void _device(Canvas c, Rect screen, double lit) {
    final img = device;
    if (img == null) {
      _bolt(c, screen, palette.gold.withValues(alpha: lit));
      return;
    }
    c.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      screen.deflate(screen.width * 0.04),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = palette.text.withValues(alpha: 0.3 + 0.7 * lit),
    );
  }

  /// The ring that snaps tight round the last completed module.
  void _lockRing(Canvas c, RRect rr, double edge) {
    final k = MilestoneSequence.lock(t);
    if (k <= 0) return;
    c.drawRRect(
      rr.inflate(edge * 0.35 * (1 - k) + edge * 0.06),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2, edge * 0.05)
        ..color = palette.gold.withValues(alpha: k),
    );
  }

  /// The burst as the last completed module locks.
  void _burst(Canvas c, Offset at, double s) {
    final k = CelebrationTimeline.burst(t);
    if (k <= 0 || k >= 1) return;
    final fade = 1 - k;
    final gold = palette.gold;
    for (var i = 0; i < 10; i++) {
      final a = i * math.pi / 5 + 0.3;
      final dir = Offset(math.cos(a), math.sin(a));
      c.drawLine(
        at + dir * s * (0.7 + 0.5 * k),
        at + dir * s * (0.9 + 1.1 * k),
        Paint()
          ..strokeWidth = s * 0.05 * fade + 1
          ..strokeCap = StrokeCap.round
          ..color = (i.isEven ? gold : palette.energyOf(0)).withValues(
            alpha: fade,
          ),
      );
    }
    final flash = CelebrationTimeline.flash(t);
    if (flash > 0) {
      c.drawCircle(
        at,
        s * (0.6 + 0.8 * k),
        Paint()
          ..shader = ui.Gradient.radial(at, s * (0.6 + 0.8 * k), [
            palette.core.withValues(alpha: 0.85 * flash),
            gold.withValues(alpha: 0),
          ]),
      );
    }
  }

  static void _bolt(Canvas c, Rect r, Color colour) {
    final w = r.width;
    final o = r.topLeft;
    final path = Path()
      ..moveTo(o.dx + w * 0.58, o.dy + w * 0.1)
      ..lineTo(o.dx + w * 0.26, o.dy + w * 0.56)
      ..lineTo(o.dx + w * 0.48, o.dy + w * 0.56)
      ..lineTo(o.dx + w * 0.4, o.dy + w * 0.92)
      ..lineTo(o.dx + w * 0.76, o.dy + w * 0.42)
      ..lineTo(o.dx + w * 0.54, o.dy + w * 0.42)
      ..close();
    c.drawPath(path, Paint()..color = colour);
  }

  static void _lock(Canvas c, Rect r, Color colour) {
    final w = r.width;
    final body = Rect.fromCenter(
      center: r.center.translate(0, w * 0.1),
      width: w * 0.42,
      height: w * 0.32,
    );
    c
      ..drawRRect(
        RRect.fromRectAndRadius(body, Radius.circular(w * 0.05)),
        Paint()..color = colour,
      )
      ..drawArc(
        Rect.fromCenter(
          center: Offset(body.center.dx, body.top),
          width: w * 0.28,
          height: w * 0.36,
        ),
        math.pi,
        math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.06
          ..color = colour,
      );
  }

  @override
  bool shouldRepaint(SectorCompletePainter old) =>
      old.t != t ||
      old.time != time ||
      old.island != island ||
      old.device != device ||
      old.palette != palette;
}
