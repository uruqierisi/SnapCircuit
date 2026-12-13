import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/design_lab/art/glyph_path.dart';
import 'package:snap_circuit/design_lab/art/glyphs.dart';

/// Original device silhouettes (GDD §13 collection), unit space −1…1.
abstract final class DeviceGlyphs {
  static List<GlyphPart> source() => [
    GlyphPart(GlyphPath.rr(-0.8, -0.8, 1.6, 1.6, 0.34), GlyphRole.housing),
    GlyphPart(
      GlyphPath.rr(-0.6, -0.6, 1.2, 1.2, 0.22),
      GlyphRole.detail,
      stroke: 0.06,
    ),
    GlyphPart(Glyphs.bolt(), GlyphRole.active),
  ];

  static List<GlyphPart> lamp() => [
    GlyphPart(
      Path.combine(
        PathOperation.union,
        Path()..addOval(
          Rect.fromCircle(center: const Offset(0, -0.2), radius: 0.56),
        ),
        GlyphPath.rr(-0.27, 0.1, 0.54, 0.32, 0.06),
      ),
      GlyphRole.active,
    ),
    GlyphPart(
      Path()
        ..moveTo(-0.2, -0.08)
        ..lineTo(-0.1, -0.3)
        ..lineTo(0, -0.1)
        ..lineTo(0.1, -0.3)
        ..lineTo(0.2, -0.08),
      GlyphRole.detail,
      stroke: 0.07,
    ),
    GlyphPart(GlyphPath.rr(-0.31, 0.38, 0.62, 0.42, 0.1), GlyphRole.housing),
    GlyphPart(
      GlyphPath.line(-0.31, 0.52, 0.31, 0.52),
      GlyphRole.detail,
      stroke: 0.06,
    ),
    GlyphPart(
      GlyphPath.line(-0.31, 0.66, 0.31, 0.66),
      GlyphRole.detail,
      stroke: 0.06,
    ),
    GlyphPart(GlyphPath.rr(-0.13, 0.8, 0.26, 0.12, 0.05), GlyphRole.housing),
  ];

  static List<GlyphPart> robot() => [
    GlyphPart(
      GlyphPath.line(0, -0.44, 0, -0.68),
      GlyphRole.detail,
      stroke: 0.09,
    ),
    GlyphPart(GlyphPath.circle(0, -0.76, 0.14), GlyphRole.active),
    GlyphPart(GlyphPath.rr(-0.9, -0.1, 0.24, 0.44, 0.08), GlyphRole.housing),
    GlyphPart(GlyphPath.rr(0.66, -0.1, 0.24, 0.44, 0.08), GlyphRole.housing),
    GlyphPart(GlyphPath.rr(-0.7, -0.44, 1.4, 1.1, 0.3), GlyphRole.housing),
    GlyphPart(GlyphPath.rr(-0.52, -0.22, 1.04, 0.5, 0.2), GlyphRole.detail),
    GlyphPart(GlyphPath.circle(-0.26, 0.03, 0.13), GlyphRole.active),
    GlyphPart(GlyphPath.circle(0.26, 0.03, 0.13), GlyphRole.active),
    GlyphPart(
      GlyphPath.line(-0.2, 0.46, 0.2, 0.46),
      GlyphRole.detail,
      stroke: 0.08,
    ),
  ];

  static List<GlyphPart> fan(double spin) => [
    GlyphPart(GlyphPath.ring(0.92, 0.74), GlyphRole.housing),
    for (var k = 0; k < 3; k++)
      GlyphPart(
        GlyphPath.blade(spin + k * 2 * math.pi / 3, 0.62),
        GlyphRole.active,
      ),
    GlyphPart(GlyphPath.circle(0, 0, 0.17), GlyphRole.housing),
  ];

  static List<GlyphPart> battery() => [
    GlyphPart(GlyphPath.rr(-0.2, -0.86, 0.4, 0.2, 0.06), GlyphRole.housing),
    GlyphPart(GlyphPath.rr(-0.48, -0.7, 0.96, 1.56, 0.18), GlyphRole.housing),
    for (final y in [-0.5, -0.1, 0.3])
      GlyphPart(GlyphPath.rr(-0.3, y, 0.6, 0.3, 0.06), GlyphRole.active),
  ];

  static List<GlyphPart> neonLamp() => [
    GlyphPart(
      Path()
        ..moveTo(-0.6, 0.12)
        ..lineTo(-0.6, -0.28)
        ..cubicTo(-0.6, -0.9, 0.6, -0.9, 0.6, -0.28)
        ..lineTo(0.6, 0.12),
      GlyphRole.active,
      stroke: 0.2,
    ),
    GlyphPart(GlyphPath.rr(-0.82, 0.12, 0.44, 0.6, 0.1), GlyphRole.housing),
    GlyphPart(GlyphPath.rr(0.38, 0.12, 0.44, 0.6, 0.1), GlyphRole.housing),
    GlyphPart(GlyphPath.rr(-0.9, 0.72, 1.8, 0.16, 0.06), GlyphRole.housing),
  ];

  static List<GlyphPart> industrialFan(double spin) => [
    GlyphPart(
      Path.combine(
        PathOperation.difference,
        GlyphPath.rr(-0.88, -0.88, 1.76, 1.76, 0.22),
        GlyphPath.circle(0, 0, 0.72),
      ),
      GlyphRole.housing,
    ),
    for (var k = 0; k < 4; k++)
      GlyphPart(GlyphPath.blade(spin + k * math.pi / 2, 0.6), GlyphRole.active),
    GlyphPart(GlyphPath.circle(0, 0, 0.16), GlyphRole.housing),
    for (final y in [-0.4, 0.0, 0.4])
      GlyphPart(
        GlyphPath.line(-0.66, y, 0.66, y),
        GlyphRole.detail,
        stroke: 0.035,
      ),
    for (final p in const [
      Offset(-0.7, -0.7),
      Offset(0.7, -0.7),
      Offset(-0.7, 0.7),
      Offset(0.7, 0.7),
    ])
      GlyphPart(GlyphPath.circle(p.dx, p.dy, 0.07), GlyphRole.detail),
  ];

  static List<GlyphPart> powerCell() => [
    GlyphPart(GlyphPath.rr(-0.16, -1.0, 0.32, 0.18, 0.05), GlyphRole.housing),
    GlyphPart(GlyphPath.hex(0.9), GlyphRole.housing),
    GlyphPart(GlyphPath.hex(0.52), GlyphRole.active),
    GlyphPart(Glyphs.bolt().transform(GlyphPath.scale(0.5)), GlyphRole.detail),
  ];

  static List<GlyphPart> advancedRobot() => [
    GlyphPart(
      GlyphPath.line(-0.42, -0.5, -0.6, -0.86),
      GlyphRole.detail,
      stroke: 0.08,
    ),
    GlyphPart(
      GlyphPath.line(0.42, -0.5, 0.6, -0.86),
      GlyphRole.detail,
      stroke: 0.08,
    ),
    GlyphPart(GlyphPath.rr(-0.76, -0.52, 1.52, 1.0, 0.24), GlyphRole.housing),
    GlyphPart(GlyphPath.rr(-0.52, 0.5, 1.04, 0.34, 0.1), GlyphRole.housing),
    GlyphPart(GlyphPath.rr(-0.58, -0.26, 1.16, 0.32, 0.16), GlyphRole.active),
    for (final x in [-0.26, 0.0, 0.26])
      GlyphPart(
        GlyphPath.line(x, 0.56, x, 0.78),
        GlyphRole.detail,
        stroke: 0.06,
      ),
  ];

  static List<GlyphPart> generator() => [
    GlyphPart(GlyphPath.rr(-0.5, -0.86, 0.22, 0.2, 0.04), GlyphRole.housing),
    GlyphPart(GlyphPath.rr(0.28, -0.86, 0.22, 0.2, 0.04), GlyphRole.housing),
    GlyphPart(GlyphPath.rr(-0.82, -0.68, 1.64, 1.36, 0.22), GlyphRole.housing),
    for (final x in [-0.62, -0.5, 0.5, 0.62])
      GlyphPart(
        GlyphPath.line(x, -0.42, x, 0.42),
        GlyphRole.detail,
        stroke: 0.05,
      ),
    GlyphPart(GlyphPath.circle(0, 0, 0.36), GlyphRole.active),
    GlyphPart(Glyphs.bolt().transform(GlyphPath.scale(0.42)), GlyphRole.detail),
  ];

  static List<GlyphPart> circuitCore() => [
    for (final t in [-0.36, 0.0, 0.36]) ...[
      GlyphPart(
        GlyphPath.line(t, -0.92, t, 0.92),
        GlyphRole.detail,
        stroke: 0.08,
      ),
      GlyphPart(
        GlyphPath.line(-0.92, t, 0.92, t),
        GlyphRole.detail,
        stroke: 0.08,
      ),
    ],
    GlyphPart(GlyphPath.rr(-0.64, -0.64, 1.28, 1.28, 0.16), GlyphRole.housing),
    GlyphPart(
      GlyphPath.rr(-0.46, -0.46, 0.92, 0.92, 0.1),
      GlyphRole.detail,
      stroke: 0.05,
    ),
    GlyphPart(GlyphPath.rr(-0.28, -0.28, 0.56, 0.56, 0.08), GlyphRole.active),
  ];
}
