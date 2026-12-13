import 'dart:math' as math;
import 'dart:ui' as ui show Image, PathMetric;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/menu/intro/intro_timeline.dart';

/// The energy layer of the startup (D-062): a soft vignette, circuit
/// traces racing in with bright spark heads, controlled sparks where they
/// land, and the flash and halo of the logo reveal. Everything is a pure
/// function of the timeline position, so a frame can be reproduced
/// exactly (tests, reduced motion). Glows are gradients, never blurs.
class IntroPainter extends CustomPainter {
  IntroPainter({required this.palette, required this.time, this.logo})
    : super(repaint: time);

  final SignaturePalette palette;

  /// The official dark-background logo, decoded. It is drawn with a
  /// lighten blend: its Midnight Navy ground equals the scene's darkest
  /// colour, so the ground vanishes and the halo shows around the
  /// artwork, which itself is drawn unaltered.
  final ui.Image? logo;

  /// Timeline position 0…1.
  final ValueListenable<double> time;

  Size? _size;
  IntroLayout? _layout;
  List<(IntroTrace, ui.PathMetric)> _traces = const [];

  void _prepare(Size size) {
    if (_size == size) return;
    _size = size;
    final l = _layout = IntroLayout(size);
    _traces = [for (final t in l.traces) (t, t.path.computeMetrics().first)];
  }

  @override
  void paint(Canvas canvas, Size size) {
    _prepare(size);
    final l = _layout;
    if (l == null) return;
    final t = time.value;
    _vignette(canvas, size, l, t);
    _halo(canvas, l, t);
    for (final (trace, metric) in _traces) {
      _trace(canvas, trace, metric, t);
    }
    _logo(canvas, l, t);
    _flash(canvas, l, t);
  }

  void _vignette(Canvas canvas, Size size, IntroLayout l, double t) {
    final k = IntroTimeline.span(t, 0, 0.3);
    if (k <= 0) return;
    final r = size.longestSide * 0.6;
    canvas.drawCircle(
      l.title,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            palette.accent.withValues(alpha: 0.16 * k),
            palette.accent.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: l.title, radius: r)),
    );
  }

  void _halo(Canvas canvas, IntroLayout l, double t) {
    final k = IntroTimeline.halo(t);
    if (k <= 0) return;
    final c = l.symbol.center;
    final r = l.symbol.width * 1.15;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            palette.energyOf(0).withValues(alpha: 0.42 * k),
            palette.accent.withValues(alpha: 0.2 * k),
            palette.accent.withValues(alpha: 0),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  void _trace(Canvas canvas, IntroTrace trace, ui.PathMetric m, double t) {
    final k = trace.drawn(t);
    if (k <= 0) return;
    final level = IntroTimeline.traceLevel(t);
    final energy = palette.energyOf(0);
    final drawn = m.extractPath(0, m.length * k);
    final w = trace.feedsLogo ? 1.0 : 0.75;
    canvas
      ..drawPath(
        drawn,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9 * w
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = palette.accent.withValues(alpha: 0.28 * level),
      )
      ..drawPath(
        drawn,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * w
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = energy.withValues(alpha: 0.9 * level),
      );
    final end = trace.points.last;
    if (k < 1) {
      final head = m.getTangentForOffset(m.length * k)?.position;
      if (head != null) _spark(canvas, head, 14 * w, 1);
    } else {
      if (!trace.feedsLogo) _pad(canvas, end, level);
      _burst(canvas, end, t - trace.end, trace.feedsLogo);
    }
  }

  /// A bright travelling spark head.
  void _spark(Canvas canvas, Offset at, double r, double k) {
    canvas
      ..drawCircle(
        at,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              palette.core.withValues(alpha: 0.95 * k),
              palette.energyOf(0).withValues(alpha: 0.5 * k),
              palette.energyOf(0).withValues(alpha: 0),
            ],
            stops: const [0, 0.35, 1],
          ).createShader(Rect.fromCircle(center: at, radius: r)),
      )
      ..drawCircle(at, r * 0.22, Paint()..color = palette.core);
  }

  void _pad(Canvas canvas, Offset at, double level) {
    canvas
      ..drawCircle(
        at,
        6,
        Paint()..color = palette.energyOf(0).withValues(alpha: 0.9 * level),
      )
      ..drawCircle(at, 2.6, Paint()..color = palette.backgroundTop);
  }

  /// Controlled sparks where a trace lands: a few short, straight rays
  /// that fly out and fade within a tenth of the timeline.
  void _burst(Canvas canvas, Offset at, double age, bool big) {
    const life = 0.1;
    if (age < 0 || age > life) return;
    final k = age / life;
    final rays = big ? 9 : 5;
    final reach = (big ? 34.0 : 18.0) * IntroTimeline.easeOut(k);
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = big ? 2.4 : 1.8
      ..color = palette.coin.withValues(alpha: 1 - k);
    for (var i = 0; i < rays; i++) {
      final a = i * 2 * math.pi / rays + (big ? 0.3 : 0.9);
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(at + dir * (reach * 0.45), at + dir * reach, paint);
    }
    _spark(canvas, at, (big ? 22 : 12) * (1 - k * 0.6), 1 - k);
  }

  void _logo(Canvas canvas, IntroLayout l, double t) {
    final image = logo;
    final k = IntroTimeline.logo(t);
    if (image == null || k <= 0) return;
    final scale = IntroTimeline.logoScale(t);
    final dst = Rect.fromCenter(
      center: l.logo.center,
      width: l.logo.width * scale,
      height: l.logo.height * scale,
    );
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      dst,
      Paint()
        ..blendMode = BlendMode.lighten
        ..filterQuality = FilterQuality.medium
        ..color = palette.core.withValues(alpha: k),
    );
  }

  void _flash(Canvas canvas, IntroLayout l, double t) {
    final k = IntroTimeline.flash(t);
    if (k == null) return;
    final c = l.symbol.center;
    canvas.drawCircle(
      c,
      l.symbol.width * (0.35 + 0.9 * IntroTimeline.easeOut(k)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 + 6 * (1 - k)
        ..color = palette.energyOf(0).withValues(alpha: 0.7 * (1 - k)),
    );
  }

  @override
  bool shouldRepaint(IntroPainter old) =>
      old.palette != palette || old.time != time || old.logo != logo;
}
