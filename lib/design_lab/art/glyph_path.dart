import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

/// Unit-space path builders shared by the lab glyphs.
abstract final class GlyphPath {
  static Path rr(double l, double t, double w, double h, double r) =>
      Path()..addRRect(RRect.fromLTRBR(l, t, l + w, t + h, Radius.circular(r)));

  static Path circle(double x, double y, double r) =>
      Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));

  static Path ring(double outer, double inner) => Path()
    ..fillType = PathFillType.evenOdd
    ..addOval(Rect.fromCircle(center: Offset.zero, radius: outer))
    ..addOval(Rect.fromCircle(center: Offset.zero, radius: inner));

  static Path line(double x1, double y1, double x2, double y2) => Path()
    ..moveTo(x1, y1)
    ..lineTo(x2, y2);

  static Path poly(List<Offset> pts) {
    final p = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final o in pts.skip(1)) {
      p.lineTo(o.dx, o.dy);
    }
    return p..close();
  }

  static Path hex(double r) => poly([
    for (var i = 0; i < 6; i++)
      Offset(
        r * math.cos(-math.pi / 2 + i * math.pi / 3),
        r * math.sin(-math.pi / 2 + i * math.pi / 3),
      ),
  ]);

  static Path blade(double angle, double length) =>
      (Path()
            ..moveTo(0, -0.1)
            ..cubicTo(0.34, -0.2, 0.26, -length, 0.02, -length)
            ..cubicTo(-0.16, -length, -0.12, -0.3, 0, -0.1)
            ..close())
          .transform(rotate(angle));

  static Float64List rotate(double a) {
    final c = math.cos(a);
    final s = math.sin(a);
    return Float64List.fromList([
      c,
      s,
      0,
      0,
      -s,
      c,
      0,
      0,
      0,
      0,
      1,
      0,
      0,
      0,
      0,
      1,
    ]);
  }

  static Float64List scale(double k) =>
      Float64List.fromList([k, 0, 0, 0, 0, k, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);
}
