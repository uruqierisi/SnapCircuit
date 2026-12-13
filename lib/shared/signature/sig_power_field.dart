import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';

/// The Home Hub's living environment: a substation of conduits that run
/// in from the screen edges, turn at right angles like circuit traces and
/// feed the core in the middle, where the hero board sits. Charge pulses
/// travel each conduit towards the core and junctions breathe as they
/// pass. Original to SNAP CIRCUIT (D-058). With [still] (reduced motion)
/// the pulses rest at fixed positions.
class SigPowerField extends StatelessWidget {
  const SigPowerField({
    required this.palette,
    required this.time,
    this.still = false,
    super.key,
  });

  final SignaturePalette palette;

  /// Seconds since the hub opened.
  final double time;
  final bool still;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: SigPowerFieldPainter(palette, still ? 0 : time),
      size: Size.infinite,
    ),
  );
}

/// Paints [SigPowerField]; public for golden-free painter tests.
class SigPowerFieldPainter extends CustomPainter {
  SigPowerFieldPainter(this.p, this.time);

  final SignaturePalette p;
  final double time;

  /// Conduits per side of the core.
  static const int perSide = 3;

  /// The hero's box within the field (the Home Hub sizes the board to it).
  static const double heroWidth = 0.62;
  static const double heroHeight = 0.82;

  /// The board's share of the hero box, so conduits end under its rim.
  static const double boardShare = 0.8;

  /// How far conduits run under the board's edge.
  static const double tuck = 10;

  static Size? _cachedFor;
  static List<SigConduit> _cached = const [];

  /// The conduit layout for [size]: deterministic, cached per size.
  static List<SigConduit> layout(Size size) {
    if (_cachedFor == size) return _cached;
    final side =
        math.min(size.width * heroWidth, size.height * heroHeight) * boardShare;
    final core = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: side,
      height: side,
    );
    final out = <SigConduit>[];
    for (var side = 0; side < 4; side++) {
      for (var k = 0; k < perSide; k++) {
        out.add(SigConduit.build(size, core, side, k, out.length));
      }
    }
    _cachedFor = size;
    return _cached = out;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final lap = SigMotion.fieldLap.inMilliseconds / 1000;
    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = p.groove.withValues(alpha: p.dark ? 0.55 : 0.35);
    for (final c in layout(size)) {
      final energy = p.energyOf(c.channel);
      canvas
        ..drawPath(c.path, groove)
        ..drawPath(
          c.path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..color = energy.withValues(alpha: p.dark ? 0.30 : 0.38),
        );
      // Phase-shifted so the conduits never pulse in step.
      final phase = (time / lap + c.offset) % 1.0;
      final at = phase * c.length;
      _pulse(canvas, c, at, energy);
      for (final j in c.joints) {
        final near = 1 - ((at - j.$2).abs() / 60).clamp(0.0, 1.0);
        canvas
          ..drawCircle(
            j.$1,
            5 + 3 * near,
            Paint()..color = energy.withValues(alpha: 0.18 + 0.4 * near),
          )
          ..drawCircle(j.$1, 2.5, Paint()..color = p.contact);
      }
    }
  }

  void _pulse(Canvas canvas, SigConduit c, double at, Color energy) {
    final start = math.max(0.0, at - 28);
    final seg = c.metric.extractPath(start, at);
    canvas
      ..drawPath(
        seg,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round
          ..color = energy.withValues(alpha: 0.22),
      )
      ..drawPath(
        seg,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = Color.alphaBlend(p.core.withValues(alpha: 0.5), energy),
      );
  }

  @override
  bool shouldRepaint(SigPowerFieldPainter old) =>
      old.time != time || old.p != p;
}

/// One conduit: an edge-to-core trace with right-angle turns.
final class SigConduit {
  SigConduit(this.path, this.channel, this.offset, this.joints)
    : metric = path.computeMetrics().first;

  /// Side 0 left, 1 top, 2 right, 3 bottom; [k] spreads conduits along
  /// the side; [index] varies channel and phase.
  factory SigConduit.build(Size size, Rect core, int side, int k, int index) {
    final f = (k + 1) / (SigPowerFieldPainter.perSide + 1);
    // A deterministic jog so the traces read as routed, not radial.
    final jog = 0.25 + 0.5 * ((index * 0.61803) % 1.0);
    final List<Offset> pts;
    switch (side) {
      case 0:
        final y = core.top + core.height * f;
        final x = core.left * jog;
        final y2 = y + (k - 1) * 22;
        pts = [
          Offset(0, y2),
          Offset(x, y2),
          Offset(x, y),
          Offset(core.left + SigPowerFieldPainter.tuck, y),
        ];
      case 1:
        final x = core.left + core.width * f;
        final y = core.top * jog;
        final x2 = x + (1 - k) * 26;
        pts = [
          Offset(x2, 0),
          Offset(x2, y),
          Offset(x, y),
          Offset(x, core.top + SigPowerFieldPainter.tuck),
        ];
      case 2:
        final y = core.top + core.height * f;
        final x = core.right + (size.width - core.right) * (1 - jog);
        final y2 = y + (1 - k) * 22;
        pts = [
          Offset(size.width, y2),
          Offset(x, y2),
          Offset(x, y),
          Offset(core.right - SigPowerFieldPainter.tuck, y),
        ];
      default:
        final x = core.left + core.width * f;
        final y = core.bottom + (size.height - core.bottom) * (1 - jog);
        final x2 = x + (k - 1) * 26;
        pts = [
          Offset(x2, size.height),
          Offset(x2, y),
          Offset(x, y),
          Offset(x, core.bottom - SigPowerFieldPainter.tuck),
        ];
    }
    final path = ui.Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final o in pts.skip(1)) {
      path.lineTo(o.dx, o.dy);
    }
    final joints = <(Offset, double)>[];
    var run = 0.0;
    for (var i = 1; i < pts.length - 1; i++) {
      run += (pts[i] - pts[i - 1]).distance;
      joints.add((pts[i], run));
    }
    return SigConduit(path, index % 3, (index * 0.37) % 1.0, joints);
  }

  final ui.Path path;
  final ui.PathMetric metric;
  final int channel;
  final double offset;

  /// Corners with their distance along the conduit.
  final List<(Offset, double)> joints;

  double get length => metric.length;
}
