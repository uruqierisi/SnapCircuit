import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/design_lab/art/concept_art.dart';
import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/design_lab/art/industrial_details.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Concept A, Industrial Precision. Anodised aluminium plates with an
/// engraved track carrying a copper conductor; brass contact pads at every
/// port; hex-nut junctions; graphite tray with machine screws. Powered
/// tracks run white-hot with a channel-coloured halo.
class IndustrialArt extends ConceptArt {
  IndustrialArt(super.p, {required super.dark});

  @override
  TraceStyle get traceStyle => TraceStyle.chamfer;

  @override
  double get conductorFraction => 0.105;

  Color get _brass => ConceptArt.mix(p.conductorIdle, p.reward, 0.45);

  @override
  void paintTray(Canvas canvas, RRect frame) {
    final w = frame.width;
    canvas.drawRRect(
      frame.shift(Offset(0, w * 0.014)),
      Paint()
        ..color = p.shadow
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.02),
    );
    canvas.drawRRect(
      frame,
      Paint()
        ..shader = Gradient.linear(
          frame.outerRect.topCenter,
          frame.outerRect.bottomCenter,
          [
            ConceptArt.mix(p.tray, p.trayHighlight, 0.35),
            p.tray,
            ConceptArt.mix(p.tray, p.trayEdge, 0.5),
          ],
          [0, 0.4, 1],
        ),
    );
    // Machined chamfer: light on top, dark underneath.
    canvas.drawRRect(
      frame.deflate(w * 0.004),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.006
        ..shader = Gradient.linear(
          frame.outerRect.topCenter,
          frame.outerRect.bottomCenter,
          [p.trayHighlight, p.trayEdge],
        ),
    );
    final inset = w * 0.03;
    for (final c in [
      frame.outerRect.topLeft + Offset(inset, inset),
      frame.outerRect.topRight + Offset(-inset, inset),
      frame.outerRect.bottomLeft + Offset(inset, -inset),
      frame.outerRect.bottomRight + Offset(-inset, -inset),
    ]) {
      industrialScrew(canvas, p, c, w * 0.013);
    }
  }

  @override
  void paintEmpty(Canvas canvas, Rect r, double radius) {
    final rr = RRect.fromRectAndRadius(
      r.deflate(r.width * 0.03),
      Radius.circular(radius),
    );
    canvas.drawRRect(rr, Paint()..color = p.empty);
    // Recessed: shadowed lip at the top, a hairline of light at the bottom.
    canvas.drawLine(
      rr.outerRect.bottomLeft + Offset(radius, -1),
      rr.outerRect.bottomRight + Offset(-radius, -1),
      Paint()
        ..color = p.emptyEdge
        ..strokeWidth = math.max(1, r.width * 0.012),
    );
  }

  @override
  void paintTile(Canvas canvas, Rect r, double radius, TileLook t) {
    final w = r.width;
    final rr = RRect.fromRectAndRadius(r, Radius.circular(radius));
    final body = t.locked ? p.locked : t.body;
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = Gradient.linear(
          r.topCenter,
          r.bottomCenter,
          [
            ConceptArt.mix(body, p.conductorHot, 0.10),
            body,
            ConceptArt.mix(body, p.trayEdge, 0.22),
          ],
          [0, 0.45, 1],
        ),
    );
    // Bead-blasted texture: faint horizontal machining lines.
    final line = Paint()
      ..color = p.tileHighlight.withValues(alpha: 0.05)
      ..strokeWidth = 1;
    for (var y = r.top + w * 0.12; y < r.bottom - w * 0.06; y += w * 0.11) {
      canvas.drawLine(
        Offset(r.left + radius, y),
        Offset(r.right - radius, y),
        line,
      );
    }
    canvas.drawRRect(
      rr.deflate(w * 0.01),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.02
        ..shader = Gradient.linear(
          r.topLeft,
          r.bottomRight,
          [
            p.tileHighlight,
            p.tileHighlight.withValues(alpha: 0),
            p.tileEdge.withValues(alpha: 0.45),
          ],
          [0, 0.5, 1],
        ),
    );
    if (t.locked) industrialLockMarks(canvas, p, r, rr);
    if (t.type == TileType.empty) return;
    ConceptArt.rotated(canvas, r, t.angle, () => _conductor(canvas, r, t));
    if (t.symbol != null && t.power != null) {
      final c = r.topLeft + Offset(w * 0.17, w * 0.17);
      canvas.drawPath(t.symbol!.path(c, w * 0.065), Paint()..color = t.power!);
    }
  }

  void _conductor(Canvas canvas, Rect r, TileLook t) {
    final w = r.width;
    final cw = w * conductorFraction;
    final path = TraceGeometry.centreline(t.type, r, traceStyle);
    Paint stroke(Color c, double width) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round;
    // Engraved track.
    canvas
      ..drawPath(
        path,
        stroke(p.tileHighlight.withValues(alpha: 0.25), cw * 2.25),
      )
      ..drawPath(path, stroke(p.groove, cw * 1.95));
    final power = t.shorted ? p.danger : t.power;
    if (power == null) {
      canvas
        ..drawPath(path, stroke(p.conductorIdle, cw))
        ..drawPath(
          path,
          stroke(
            ConceptArt.mix(p.conductorIdle, p.conductorHot, 0.45),
            cw * 0.28,
          ),
        );
    } else {
      final glow = 0.45 + 0.35 * ConceptArt.wave(t.pulse);
      canvas
        ..drawPath(
          path,
          stroke(power.withValues(alpha: glow), cw * 2.4)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, cw * 0.9),
        )
        ..drawPath(path, stroke(power, cw * 1.05))
        ..drawPath(
          path,
          stroke(p.conductorHot.withValues(alpha: 0.95), cw * 0.42),
        );
    }
    final pad = power == null
        ? _brass
        : ConceptArt.mix(power, p.conductorHot, 0.35);
    for (final port in TraceGeometry.ports(t.type, r)) {
      final along = (port - r.center).direction;
      final vertical =
          along.abs() > math.pi / 4 && along.abs() < 3 * math.pi / 4;
      final size = vertical
          ? Size(cw * 2.6, cw * 0.7)
          : Size(cw * 0.7, cw * 2.6);
      final inward = port + (r.center - port) * (cw * 0.35 / (w / 2));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: inward,
            width: size.width,
            height: size.height,
          ),
          Radius.circular(cw * 0.2),
        ),
        Paint()..color = pad,
      );
    }
    if (TraceGeometry.hasJunction(t.type)) {
      final c = r.center;
      final nut = Path();
      for (var i = 0; i < 6; i++) {
        final a = math.pi / 6 + i * math.pi / 3;
        final o = c + Offset(math.cos(a), math.sin(a)) * cw * 1.35;
        i == 0 ? nut.moveTo(o.dx, o.dy) : nut.lineTo(o.dx, o.dy);
      }
      canvas
        ..drawPath(
          nut..close(),
          Paint()
            ..shader = Gradient.linear(c - Offset(cw, cw), c + Offset(cw, cw), [
              p.housing,
              p.housingShade,
            ]),
        )
        ..drawCircle(c, cw * 0.55, Paint()..color = power ?? p.conductorIdle);
    }
  }

  @override
  void paintLink(
    Canvas canvas,
    Offset edge,
    Offset device,
    double width,
    Color? power,
  ) {
    final paint = Paint()
      ..strokeWidth = width * 1.5
      ..strokeCap = StrokeCap.round
      ..color = p.housingShade;
    canvas
      ..drawLine(edge, device, paint)
      ..drawLine(
        edge,
        device,
        paint
          ..strokeWidth = width * 0.7
          ..color = power ?? p.conductorIdle,
      );
  }

  @override
  void paintDevice(Canvas canvas, Offset centre, double size, DeviceLook d) {
    final r = size / 2;
    if (d.mood == DeviceMood.celebrate) {
      canvas.drawCircle(
        centre,
        r * (1.08 + 0.06 * ConceptArt.wave(d.time)),
        Paint()
          ..color = d.channel.withValues(alpha: 0.45)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.25),
      );
    }
    canvas
      ..drawCircle(
        centre.translate(0, r * 0.08),
        r,
        Paint()
          ..color = p.shadow
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.12),
      )
      ..drawCircle(
        centre,
        r,
        Paint()
          ..shader = Gradient.linear(
            centre - Offset(0, r),
            centre + Offset(0, r),
            [ConceptArt.mix(p.housing, p.conductorHot, 0.3), p.housingShade],
          ),
      )
      ..drawCircle(centre, r * 0.8, Paint()..color = p.glassOff);
    for (var i = 0; i < 4; i++) {
      final a = math.pi / 4 + i * math.pi / 2;
      industrialScrew(
        canvas,
        p,
        centre + Offset(math.cos(a), math.sin(a)) * r * 0.9,
        r * 0.06,
      );
    }
    if (d.mood == DeviceMood.wrong) {
      canvas.drawCircle(
        centre,
        r * 0.98,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.1
          ..color = p.danger,
      );
    }
    final spin = d.lit ? d.time * 6 : 0.0;
    _glyph(
      canvas,
      centre,
      size * 0.6,
      Glyphs.device(d.device, spin: spin),
      d.channel,
      d.lit,
    );
    if (d.showBadge) {
      final b = centre + Offset(r * 0.72, r * 0.72);
      canvas
        ..drawCircle(b, r * 0.27, Paint()..color = p.trayEdge)
        ..drawCircle(b, r * 0.22, Paint()..color = p.tray)
        ..drawPath(d.symbol.path(b, r * 0.13), Paint()..color = d.channel);
    }
  }

  void _glyph(
    Canvas canvas,
    Offset c,
    double size,
    List<GlyphPart> parts,
    Color tint,
    bool lit,
  ) {
    final glowParts = lit
        ? parts.where((x) => x.role == GlyphRole.active).toList()
        : const <GlyphPart>[];
    ConceptArt.paintParts(canvas, c, size, glowParts, (_, k) {
      return Paint()
        ..color = tint.withValues(alpha: 0.85)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, k * 0.22);
    });
    ConceptArt.paintParts(canvas, c, size, parts, (part, k) {
      return switch (part.role) {
        GlyphRole.housing =>
          Paint()
            ..shader = Gradient.linear(c - Offset(0, k), c + Offset(0, k), [
              ConceptArt.mix(p.housing, p.conductorHot, 0.4),
              p.housingShade,
            ]),
        GlyphRole.active =>
          Paint()
            ..color = lit
                ? ConceptArt.mix(tint, p.conductorHot, 0.25)
                : ConceptArt.mix(p.glassOff, p.housing, 0.25),
        GlyphRole.detail =>
          Paint()
            ..color = lit
                ? p.conductorHot.withValues(alpha: 0.9)
                : p.housingShade,
      };
    });
  }

  @override
  void paintGlyph(
    Canvas canvas,
    Offset centre,
    double size,
    List<GlyphPart> parts, {
    required Color tint,
    bool emphasis = true,
  }) => _glyph(canvas, centre, size, parts, tint, emphasis);
}
