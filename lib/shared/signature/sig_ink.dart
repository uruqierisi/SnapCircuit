import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';

/// Shared shading for Concept D game objects (icons, boosters) in unit
/// space: −1…1, y down, light from the top.
final class SigInk {
  const SigInk(this.c, this.p);

  final Canvas c;
  final SignaturePalette p;

  static Color mix(Color a, Color b, double k) => Color.lerp(a, b, k) ?? a;

  void solid(
    Path path,
    Color base, {
    double outline = 0.05,
    double light = 0.32,
  }) {
    final b = path.getBounds();
    c
      ..drawPath(
        path.shift(const Offset(0, 0.07)),
        Paint()..color = mix(base, p.groove, 0.55),
      )
      ..drawPath(
        path,
        Paint()
          ..shader = LinearGradientShader.vertical(b, [
            mix(base, p.core, light),
            base,
            mix(base, p.groove, 0.25),
          ]),
      )
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = outline
          ..strokeJoin = StrokeJoin.round
          ..color = mix(base, p.groove, 0.6),
      );
  }

  void streak(Offset a, Offset b, {double width = 0.09, double alpha = 0.6}) =>
      c.drawLine(
        a,
        b,
        Paint()
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..color = p.core.withValues(alpha: alpha),
      );

  void glow(Offset at, double r, Color colour, double k) {
    if (k <= 0) return;
    c.drawCircle(
      at,
      r,
      Paint()
        ..shader = ui.Gradient.radial(at, r, [
          colour.withValues(alpha: 0.7 * k),
          colour.withValues(alpha: 0),
        ]),
    );
  }

  Paint line(Color colour, double w) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = colour;

  static Path rr(double l, double t, double w, double h, double r) =>
      Path()..addRRect(RRect.fromLTRBR(l, t, l + w, t + h, Radius.circular(r)));

  static Path circle(double x, double y, double r) =>
      Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));

  static Path poly(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final o in pts.skip(1)) {
      path.lineTo(o.dx, o.dy);
    }
    return path..close();
  }

  static Path star(double outer, double inner, {double dy = 0}) => poly([
    for (var i = 0; i < 10; i++)
      Offset(
        (i.isEven ? outer : inner) * math.cos(-math.pi / 2 + i * math.pi / 5),
        (i.isEven ? outer : inner) * math.sin(-math.pi / 2 + i * math.pi / 5) +
            dy,
      ),
  ]);

  static Path heart() => Path()
    ..moveTo(0, 0.86)
    ..cubicTo(-0.5, 0.5, -1.0, 0.1, -0.96, -0.32)
    ..cubicTo(-0.92, -0.78, -0.36, -0.94, 0, -0.5)
    ..cubicTo(0.36, -0.94, 0.92, -0.78, 0.96, -0.32)
    ..cubicTo(1.0, 0.1, 0.5, 0.5, 0, 0.86)
    ..close();
}

/// Vertical three-stop gradient helper.
abstract final class LinearGradientShader {
  static ui.Shader vertical(Rect b, List<Color> colours) =>
      ui.Gradient.linear(b.topCenter, b.bottomCenter, colours, [0, 0.5, 1]);
}

/// Paints a unit-space drawing into a square widget of [size].
class SigArt extends StatelessWidget {
  const SigArt({
    required this.size,
    required this.draw,
    this.semantics,
    this.look,
    this.opacity = 1,
    super.key,
  });

  final double size;
  final void Function(Canvas canvas) draw;
  final String? semantics;

  /// Everything [draw] depends on, when known: the art then repaints only
  /// when it changes (Phase 18D Part 2). Without it, every rebuild
  /// repaints, which a per-frame rebuild turns into a repaint per frame.
  final Object? look;

  /// Fades the art inside its own paint, so no `Opacity` layer (and no
  /// repaint boundary) is needed around it.
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final art = SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _UnitPainter(draw, look, opacity)),
    );
    final label = semantics;
    return label == null
        ? ExcludeSemantics(child: art)
        : Semantics(label: label, image: true, child: art);
  }
}

class _UnitPainter extends CustomPainter {
  _UnitPainter(this.draw, this.look, this.opacity);

  final void Function(Canvas canvas) draw;
  final Object? look;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0) return;
    final faded = opacity < 1;
    if (faded) {
      canvas.saveLayer(
        (Offset.zero & size).inflate(size.shortestSide),
        Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
      );
    }
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.shortestSide / 2);
    draw(canvas);
    canvas.restore();
    if (faded) canvas.restore();
  }

  @override
  bool shouldRepaint(_UnitPainter old) =>
      look == null || old.look != look || old.opacity != opacity;
}
