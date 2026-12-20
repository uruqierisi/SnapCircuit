import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Concept D tile artwork (Phase 5.4), rendered once into cached rasters:
/// * **body**: a precise module with a subtle side wall and a crisp top
///   highlight. Neutral when unpowered, the channel's deep colour when
///   powered, steel with corner bolts when locked. It never rotates, so
///   the light stays fixed to the screen;
/// * **idle track**: a shallow recess with a constant-width conductor,
///   45° chamfered bends, edge-connector fingers that meet the neighbour's
///   across the gap, and a via ring at junctions (orientation 0, rotated
///   when drawn);
/// * **lit track**: the same geometry as light: a restrained halo, a dark
///   casing, the channel band and a white-hot core.
///
/// Per frame a tile is two or three image blits; nothing is blurred live.
final class SigTileArt {
  SigTileArt(this.p, {required this.pixelRatio});

  final SignaturePalette p;
  final double pixelRatio;

  final Map<Object, Image> _cache = {};

  /// Margin around a tile inside its raster (room for shadow and halo).
  static const double margin = 0.18;

  static Color mix(Color a, Color b, double t) => Color.lerp(a, b, t) ?? a;

  /// Conductor centreline at orientation 0 in [r]. Corners bend through a
  /// 45° chamfer, like a printed circuit trace.
  static Path track(TileType type, Rect r) {
    final c = r.center;
    final k = r.width * SigGeometry.chamfer;
    final path = Path();
    switch (type) {
      case TileType.straight:
        path
          ..moveTo(c.dx, r.top)
          ..lineTo(c.dx, r.bottom);
      case TileType.corner:
        path
          ..moveTo(c.dx, r.top)
          ..lineTo(c.dx, c.dy - k)
          ..lineTo(c.dx + k, c.dy)
          ..lineTo(r.right, c.dy);
      case TileType.tee:
        path
          ..moveTo(c.dx, r.top)
          ..lineTo(c.dx, r.bottom)
          ..moveTo(c.dx, c.dy)
          ..lineTo(r.right, c.dy);
      case TileType.cross:
        path
          ..moveTo(c.dx, r.top)
          ..lineTo(c.dx, r.bottom)
          ..moveTo(r.left, c.dy)
          ..lineTo(r.right, c.dy);
      case TileType.empty:
        break;
    }
    return path;
  }

  /// Points a pulse follows from the [from] port to the [to] port of a
  /// tile at [r], on the same geometry as [track] (world directions).
  static List<Offset> route(
    TileType type,
    Rect r,
    Direction from,
    Direction to,
  ) {
    final c = r.center;
    Offset edge(Direction d) => c + offset(d) * (r.width / 2);
    final straight = from.opposite == to;
    if (type == TileType.corner && !straight) {
      final k = r.width * SigGeometry.chamfer;
      return [edge(from), c + offset(from) * k, c + offset(to) * k, edge(to)];
    }
    return [edge(from), c, edge(to)];
  }

  static Offset offset(Direction d) => switch (d) {
    Direction.north => const Offset(0, -1),
    Direction.east => const Offset(1, 0),
    Direction.south => const Offset(0, 1),
    Direction.west => const Offset(-1, 0),
  };

  static List<Offset> ports(TileType type, Rect r) => [
    for (final d in type.basePorts.directions)
      r.center + offset(d) * (r.width / 2),
  ];

  static bool junction(TileType t) => t == TileType.tee || t == TileType.cross;

  Image _raster(Object key, double size, void Function(Canvas, Rect) paint) {
    final hit = _cache[key];
    if (hit != null) return hit;
    final m = size * margin;
    final full = size + 2 * m;
    final px = (full * pixelRatio).ceil();
    final rec = PictureRecorder();
    final canvas = Canvas(rec)..scale(pixelRatio);
    paint(canvas, Rect.fromLTWH(m, m, size, size));
    final img = rec.endRecording().toImageSync(px, px);
    return _cache[key] = img;
  }

  /// Destination of a raster for a tile at [r].
  static Rect dest(Rect r) => r.inflate(r.width * margin);

  /// The module body. [channel] null is the unpowered neutral face.
  Image body(double size, {bool locked = false, int? channel}) =>
      _raster(('body', locked, channel, size.round()), size, (c, r) {
        final radius = Radius.circular(size * SigGeometry.tileRadius);
        final face = channel == null
            ? (locked ? p.lockedBody : p.tileFace)
            : p.energyBodyOf(channel);
        final wall = channel == null && !locked
            ? p.tileWall
            : mix(face, p.casing, 0.45);
        final bevel = size * SigGeometry.bevel;
        final rr = RRect.fromRectAndRadius(r, radius);
        // Contact shadow: short and crisp, so tiles read as separate parts.
        c
          ..drawRRect(
            rr.shift(Offset(0, bevel * 1.2)),
            Paint()
              ..color = p.groove.withValues(alpha: p.dark ? 0.55 : 0.35)
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, size * 0.02),
          )
          ..drawRRect(rr, Paint()..color = wall);
        final top = RRect.fromRectAndRadius(
          Rect.fromLTRB(r.left, r.top, r.right, r.bottom - bevel),
          radius,
        );
        c.drawRRect(
          top,
          Paint()
            ..shader = Gradient.linear(r.topCenter, r.bottomCenter, [
              mix(face, p.core, channel == null ? 0.05 : 0.1),
              face,
            ]),
        );
        // Crisp top highlight that fades down the sides.
        c.drawRRect(
          top.deflate(size * 0.008),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1, size * 0.016)
            ..shader = Gradient.linear(r.topCenter, r.center, [
              p.core.withValues(alpha: p.dark || channel != null ? 0.3 : 0.9),
              p.core.withValues(alpha: 0),
            ]),
        );
        if (locked) _bolts(c, top.outerRect, size, face);
      });

  void _bolts(Canvas c, Rect r, double s, Color face) {
    // Corner bolts and an inset frame: a fixed part, recognisable by shape.
    final inset = s * 0.13;
    final frame = r.deflate(s * 0.055);
    c.drawRRect(
      RRect.fromRectAndRadius(frame, Radius.circular(s * 0.07)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, s * 0.022)
        ..color = mix(face, p.casing, 0.4),
    );
    for (final o in [
      r.topLeft + Offset(inset, inset),
      r.topRight + Offset(-inset, inset),
      r.bottomLeft + Offset(inset, -inset),
      r.bottomRight + Offset(-inset, -inset),
    ]) {
      final rad = s * 0.05;
      c
        ..drawCircle(o + Offset(0, s * 0.008), rad, Paint()..color = p.casing)
        ..drawCircle(o, rad, Paint()..color = mix(face, p.core, 0.45))
        ..drawLine(
          o + Offset(-rad * 0.6, rad * 0.6),
          o + Offset(rad * 0.6, -rad * 0.6),
          Paint()
            ..strokeWidth = math.max(1, s * 0.014)
            ..color = mix(face, p.casing, 0.5),
        );
    }
  }

  /// The unpowered conductor in its recess.
  Image trackIdle(TileType type, double size, {bool locked = false}) =>
      _raster(('idle', type, locked, size.round()), size, (c, r) {
        final face = locked ? p.lockedBody : p.tileFace;
        final metal = locked ? p.lockedInlay : p.inlay;
        final recess = locked ? mix(face, p.casing, 0.3) : p.tileGroove;
        final path = track(type, r);
        c
          ..drawPath(path, _stroke(size * SigGeometry.groove, recess))
          ..drawPath(path, _stroke(size * SigGeometry.trace, metal));
        _fingers(c, type, r, size, metal);
        if (junction(type)) _via(c, r.center, size, metal, recess);
      });

  /// The powered conductor: halo, casing, channel band, white-hot core.
  Image trackLit(TileType type, Color energy, double size) =>
      _raster(('lit', type, energy, size.round()), size, (c, r) {
        final path = track(type, r);
        final core = _coreFor(energy);
        c
          ..drawPath(
            path,
            _stroke(
              size * SigGeometry.litCasing * 1.7,
              energy.withValues(alpha: 0.38),
            )..maskFilter = MaskFilter.blur(BlurStyle.normal, size * 0.045),
          )
          ..drawPath(path, _stroke(size * SigGeometry.litCasing, p.casing))
          ..drawPath(path, _stroke(size * SigGeometry.litBand, energy))
          ..drawPath(path, _stroke(size * SigGeometry.litCore, core));
        _fingers(c, type, r, size, energy, core: core);
        if (junction(type)) _via(c, r.center, size, core, energy);
      });

  /// The inner highlight that goes with light [energy] (its identity's
  /// tinted core on a level, else the palette's white-hot core).
  Color _coreFor(Color energy) {
    final i = p.energy.indexOf(energy);
    return i < 0 ? p.core : p.coreOf(i);
  }

  static Paint _stroke(double w, Color col) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeJoin = StrokeJoin.round
    ..color = col;

  /// Edge-connector fingers at each port: flush with the tile edge so two
  /// neighbours' fingers face each other exactly across the gap.
  void _fingers(
    Canvas c,
    TileType type,
    Rect r,
    double size,
    Color fill, {
    Color? core,
  }) {
    final w = size * SigGeometry.finger;
    final d = size * SigGeometry.fingerDepth;
    for (final dir in type.basePorts.directions) {
      final o = offset(dir);
      final edge = r.center + o * (size / 2);
      final centre = edge - o * (d / 2);
      final rect = Rect.fromCenter(
        center: centre,
        width: o.dx == 0 ? w : d,
        height: o.dx == 0 ? d : w,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(d * 0.35)),
        Paint()..color = fill,
      );
      if (core != null) {
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: centre,
              width: o.dx == 0 ? w * 0.55 : d * 0.4,
              height: o.dx == 0 ? d * 0.4 : w * 0.55,
            ),
            Radius.circular(d * 0.2),
          ),
          Paint()..color = core,
        );
      }
    }
  }

  /// A via ring at a junction.
  void _via(Canvas c, Offset at, double size, Color ring, Color hole) {
    c
      ..drawCircle(at, size * 0.1, Paint()..color = ring)
      ..drawCircle(at, size * 0.042, Paint()..color = hole);
  }

  /// Draws [img] (a raster from this class) for a tile at [r], rotated by
  /// [angle] and scaled by [scale], with [opacity].
  static void blit(
    Canvas canvas,
    Image img,
    Rect r, {
    double angle = 0,
    double scale = 1,
    double opacity = 1,
    Paint? paint,
  }) {
    final dst = dest(r);
    final src = Rect.fromLTWH(
      0,
      0,
      img.width.toDouble(),
      img.height.toDouble(),
    );
    final pnt = (paint ?? Paint())
      ..filterQuality = FilterQuality.medium
      ..color = Color.fromRGBO(255, 255, 255, opacity.clamp(0, 1));
    if (angle == 0 && scale == 1) {
      canvas.drawImageRect(img, src, dst, pnt);
      return;
    }
    canvas
      ..save()
      ..translate(r.center.dx, r.center.dy)
      ..rotate(angle)
      ..scale(scale)
      ..translate(-r.center.dx, -r.center.dy)
      ..drawImageRect(img, src, dst, pnt)
      ..restore();
  }

  /// Frees every raster (call when the board size or theme changes).
  void dispose() {
    for (final img in _cache.values) {
      img.dispose();
    }
    _cache.clear();
  }
}
