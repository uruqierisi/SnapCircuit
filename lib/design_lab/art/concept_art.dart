import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:snap_circuit/app/theme/concepts/concept_palette.dart';
import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/game/board/channel_symbol.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Device state shown by a concept.
enum DeviceMood { off, on, wrong, celebrate }

/// Everything a concept needs to paint one tile. Conductor geometry is the
/// orientation-0 shape turned by [angle]; concepts rotate only the parts that
/// turn, so lighting and depth stay fixed to the screen.
final class TileLook {
  const TileLook({
    required this.type,
    required this.locked,
    required this.body,
    this.angle = 0,
    this.power,
    this.shorted = false,
    this.symbol,
    this.pulse = 0,
  });

  final TileType type;
  final bool locked;

  /// Decorative body colour for this cell (concepts may ignore it).
  final Color body;

  /// Visual rotation in radians (logical orientation plus animation).
  final double angle;

  /// Channel colour when powered, null when unpowered.
  final Color? power;
  final bool shorted;

  /// Channel symbol, shown on powered tiles of multi-channel levels.
  final ChannelSymbol? symbol;

  /// Phase (0…1) of the travelling energy wave at this tile.
  final double pulse;

  bool get powered => power != null;
}

/// Everything a concept needs to paint one terminal device.
final class DeviceLook {
  const DeviceLook({
    required this.device,
    required this.channel,
    required this.symbol,
    required this.mood,
    this.time = 0,
    this.showBadge = true,
  });

  final LabDevice device;
  final Color channel;
  final ChannelSymbol symbol;
  final DeviceMood mood;
  final double time;
  final bool showBadge;

  bool get lit => mood == DeviceMood.on || mood == DeviceMood.celebrate;
}

/// Corner style of conductor traces.
enum TraceStyle { chamfer, round }

/// Conductor centrelines for orientation 0, in the coordinates of [r].
abstract final class TraceGeometry {
  static Path centreline(TileType type, Rect r, TraceStyle style) {
    final c = r.center;
    final p = Path();
    switch (type) {
      case TileType.straight:
        p
          ..moveTo(c.dx, r.top)
          ..lineTo(c.dx, r.bottom);
      case TileType.corner:
        p.moveTo(c.dx, r.top);
        if (style == TraceStyle.round) {
          p.arcTo(
            Rect.fromCircle(center: r.topRight, radius: r.width / 2),
            3.141592653589793,
            -1.5707963267948966,
            false,
          );
        } else {
          final k = r.width * 0.17;
          p
            ..lineTo(c.dx, c.dy - k)
            ..lineTo(c.dx + k, c.dy)
            ..lineTo(r.right, c.dy);
        }
      case TileType.tee:
        p
          ..moveTo(c.dx, r.top)
          ..lineTo(c.dx, r.bottom)
          ..moveTo(c.dx, c.dy)
          ..lineTo(r.right, c.dy);
      case TileType.cross:
        p
          ..moveTo(c.dx, r.top)
          ..lineTo(c.dx, r.bottom)
          ..moveTo(r.left, c.dy)
          ..lineTo(r.right, c.dy);
      case TileType.empty:
        break;
    }
    return p;
  }

  /// Edge midpoints of the orientation-0 ports.
  static List<Offset> ports(TileType type, Rect r) => [
    for (final d in type.basePorts.directions)
      switch (d) {
        Direction.north => r.topCenter,
        Direction.east => r.centerRight,
        Direction.south => r.bottomCenter,
        Direction.west => r.centerLeft,
      },
  ];

  static bool hasJunction(TileType type) =>
      type == TileType.tee || type == TileType.cross;
}

/// A concept's material language. One instance per concept and brightness.
abstract class ConceptArt {
  ConceptArt(this.p, {required this.dark});

  final ConceptPalette p;
  final bool dark;

  TraceStyle get traceStyle;

  /// Fraction of the tile width used by the conductor.
  double get conductorFraction;

  void paintTray(Canvas canvas, RRect frame);

  void paintEmpty(Canvas canvas, Rect r, double radius);

  /// Paints [t] into [r].
  void paintTile(Canvas canvas, Rect r, double radius, TileLook t);

  /// Runs [paint] with the canvas turned by [angle] around [r]'s centre.
  static void rotated(
    Canvas canvas,
    Rect r,
    double angle,
    void Function() paint,
  ) {
    if (angle == 0) return paint();
    canvas
      ..save()
      ..translate(r.center.dx, r.center.dy)
      ..rotate(angle)
      ..translate(-r.center.dx, -r.center.dy);
    paint();
    canvas.restore();
  }

  /// 0…1 brightness of the travelling wave at [phase].
  static double wave(double phase) => 0.5 + 0.5 * math.sin(phase * 2 * math.pi);

  /// The short link from a tile edge to a terminal device.
  void paintLink(
    Canvas canvas,
    Offset edge,
    Offset device,
    double width,
    Color? power,
  );

  void paintDevice(Canvas canvas, Offset centre, double size, DeviceLook d);

  /// Paints a booster or HUD glyph; [emphasis] lights the active parts.
  void paintGlyph(
    Canvas canvas,
    Offset centre,
    double size,
    List<GlyphPart> parts, {
    required Color tint,
    bool emphasis = true,
  });

  /// Places unit-space [parts] at [centre] with [size] (diameter) and calls
  /// [paintFor] for each, with the stroke width already in pixels.
  static void paintParts(
    Canvas canvas,
    Offset centre,
    double size,
    List<GlyphPart> parts,
    Paint? Function(GlyphPart part, double scale) paintFor,
  ) {
    final k = size / 2;
    final m = Float64List.fromList([
      k, 0, 0, 0, //
      0, k, 0, 0, //
      0, 0, 1, 0, //
      centre.dx, centre.dy, 0, 1,
    ]);
    for (final part in parts) {
      final paint = paintFor(part, k);
      if (paint == null) continue;
      if (part.isStroke) {
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = part.stroke * k
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
      }
      canvas.drawPath(part.path.transform(m), paint);
    }
  }

  /// [c] mixed toward [to] by [t].
  static Color mix(Color c, Color to, double t) => Color.lerp(c, to, t) ?? c;
}
