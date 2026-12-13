import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/design_lab/art/concept_art.dart';
import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Concept C, Premium Modern Casual. Large soft-white slabs with a short
/// depth lip; a powered slab floods with its saturated channel colour and
/// its conductor turns pure white. Rounded traces, round device badges,
/// no decorative noise.
class ModernArt extends ConceptArt {
  ModernArt(super.p, {required super.dark});

  @override
  TraceStyle get traceStyle => TraceStyle.round;

  @override
  double get conductorFraction => 0.15;

  @override
  void paintTray(Canvas canvas, RRect frame) {
    final w = frame.width;
    canvas
      ..drawRRect(
        frame.shift(Offset(0, w * 0.01)),
        Paint()
          ..color = p.shadow
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.025),
      )
      ..drawRRect(frame, Paint()..color = p.tray)
      ..drawRRect(
        frame.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..shader = Gradient.linear(
            frame.outerRect.topCenter,
            frame.outerRect.bottomCenter,
            [p.trayEdge, p.trayHighlight],
          ),
      );
  }

  @override
  void paintEmpty(Canvas canvas, Rect r, double radius) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        r.deflate(r.width * 0.06),
        Radius.circular(radius),
      ),
      Paint()..color = p.empty,
    );
  }

  /// Face colour and lip colour of a tile.
  (Color, Color) _tones(TileLook t) {
    final power = t.shorted ? p.danger : t.power;
    if (power != null) {
      return (power, ConceptArt.mix(power, p.trayEdge, dark ? 0.45 : 0.32));
    }
    final face = t.locked ? p.locked : p.tileBodies.first;
    return (face, ConceptArt.mix(face, p.tileEdge, dark ? 0.7 : 0.9));
  }

  @override
  void paintTile(Canvas canvas, Rect r, double radius, TileLook t) {
    final w = r.width;
    final lip = w * 0.055;
    final (face, edge) = _tones(t);
    final top = Rect.fromLTRB(r.left, r.top, r.right, r.bottom - lip);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          r.shift(Offset(0, lip * 0.6)),
          Radius.circular(radius),
        ),
        Paint()
          ..color = p.shadow
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, lip),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(r, Radius.circular(radius)),
        Paint()..color = edge,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(top, Radius.circular(radius)),
        Paint()
          ..shader = Gradient.linear(top.topCenter, top.bottomCenter, [
            ConceptArt.mix(face, p.conductorHot, t.powered ? 0.12 : 0.04),
            face,
          ]),
      );
    if (t.type != TileType.empty) {
      final square = Rect.fromCenter(center: top.center, width: w, height: w);
      canvas
        ..save()
        ..clipRRect(RRect.fromRectAndRadius(top, Radius.circular(radius)));
      ConceptArt.rotated(
        canvas,
        square,
        t.angle,
        () => _conductor(canvas, square, t),
      );
      canvas.restore();
    }
    if (t.locked) _lockBadge(canvas, top, w, t.powered);
    if (t.symbol != null && t.powered) {
      canvas.drawPath(
        t.symbol!.path(top.topLeft + Offset(w * 0.15, w * 0.15), w * 0.06),
        Paint()..color = p.conductorHot.withValues(alpha: 0.9),
      );
    }
  }

  void _conductor(Canvas canvas, Rect r, TileLook t) {
    final cw = r.width * conductorFraction;
    final path = TraceGeometry.centreline(t.type, r, traceStyle);
    final colour = t.powered || t.shorted ? p.conductorHot : p.conductorIdle;
    if (t.powered) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = cw * 1.9
          ..strokeJoin = StrokeJoin.round
          ..color = p.conductorHot.withValues(
            alpha: 0.18 + 0.14 * ConceptArt.wave(t.pulse),
          )
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, cw * 0.5),
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = cw
        ..strokeJoin = StrokeJoin.round
        ..color = colour,
    );
    if (TraceGeometry.hasJunction(t.type)) {
      canvas.drawCircle(r.center, cw * 0.95, Paint()..color = colour);
    }
  }

  void _lockBadge(Canvas canvas, Rect top, double w, bool powered) {
    final c = top.topRight + Offset(-w * 0.17, w * 0.17);
    canvas.drawCircle(
      c,
      w * 0.12,
      Paint()..color = powered ? p.conductorHot : p.lockedMark,
    );
    paintGlyph(
      canvas,
      c,
      w * 0.15,
      Glyphs.icon(LabIcon.lock),
      tint: powered ? p.lockedMark : p.tileBodies.first,
      emphasis: false,
    );
  }

  @override
  void paintLink(
    Canvas canvas,
    Offset edge,
    Offset device,
    double width,
    Color? power,
  ) {
    canvas.drawLine(
      edge,
      device,
      Paint()
        ..strokeWidth = width * 1.1
        ..strokeCap = StrokeCap.round
        ..color = power ?? p.conductorIdle,
    );
  }

  @override
  void paintDevice(Canvas canvas, Offset centre, double size, DeviceLook d) {
    final r = size / 2;
    final lit = d.lit;
    final disc = switch (d.mood) {
      DeviceMood.wrong => p.danger,
      DeviceMood.off => p.housing,
      _ => d.channel,
    };
    if (d.mood == DeviceMood.celebrate) {
      canvas.drawCircle(
        centre,
        r * (1.05 + 0.1 * ConceptArt.wave(d.time)),
        Paint()..color = d.channel.withValues(alpha: 0.28),
      );
    }
    canvas
      ..drawCircle(
        centre.translate(0, r * 0.12),
        r * 0.94,
        Paint()
          ..color = p.shadow
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.1),
      )
      ..drawCircle(
        centre.translate(0, r * 0.08),
        r * 0.94,
        Paint()..color = ConceptArt.mix(disc, p.trayEdge, lit ? 0.32 : 0.6),
      )
      ..drawCircle(centre, r * 0.94, Paint()..color = disc);
    if (!lit) {
      canvas.drawCircle(
        centre,
        r * 0.94,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = p.housingShade,
      );
    }
    final spin = lit ? d.time * 6 : 0.0;
    final parts = Glyphs.device(d.device, spin: spin);
    final ink = lit ? p.conductorHot : p.glassOff;
    ConceptArt.paintParts(canvas, centre, size * 0.58, parts, (part, k) {
      return Paint()
        ..color = switch (part.role) {
          GlyphRole.housing => ink,
          GlyphRole.active =>
            lit
                ? ConceptArt.mix(p.reward, p.conductorHot, 0.35)
                : p.conductorIdle,
          GlyphRole.detail =>
            lit ? ConceptArt.mix(disc, p.trayEdge, 0.3) : p.housingShade,
        };
    });
    if (d.showBadge) {
      final b = centre + Offset(r * 0.72, r * 0.72);
      canvas
        ..drawCircle(b, r * 0.27, Paint()..color = p.panel)
        ..drawCircle(b, r * 0.21, Paint()..color = d.channel)
        ..drawPath(d.symbol.path(b, r * 0.11), Paint()..color = p.conductorHot);
    }
  }

  @override
  void paintGlyph(
    Canvas canvas,
    Offset centre,
    double size,
    List<GlyphPart> parts, {
    required Color tint,
    bool emphasis = true,
  }) {
    ConceptArt.paintParts(canvas, centre, size, parts, (part, k) {
      return Paint()
        ..color = switch (part.role) {
          GlyphRole.active => tint,
          GlyphRole.housing =>
            emphasis ? ConceptArt.mix(tint, p.text, 0.55) : tint,
          GlyphRole.detail => ConceptArt.mix(tint, p.trayEdge, 0.35),
        };
    });
  }

  /// Corner radius scale: C uses the top of the 8–12 % band.
  static double radiusFor(double tile) => math.max(4, tile * 0.12);
}
