import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/design_lab/art/concept_art.dart';
import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/design_lab/art/neon_details.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Concept B, Electric Neon. Midnight glass tiles carrying gas-discharge
/// tubes: dim hollow glass when idle, a saturated tube with a white-hot core
/// and a travelling spark when powered. HUD-style corner brackets frame the
/// board. Light mode keeps the tubes but on frosted white glass.
class NeonArt extends ConceptArt {
  NeonArt(super.p, {required super.dark});

  final NeonSparks _sparks = NeonSparks();

  @override
  TraceStyle get traceStyle => TraceStyle.chamfer;

  @override
  double get conductorFraction => 0.085;

  double get _glow => dark ? 1.0 : 0.55;

  @override
  void paintTray(Canvas canvas, RRect frame) {
    final w = frame.width;
    final box = frame.outerRect;
    canvas
      ..drawRRect(
        frame.shift(Offset(0, w * 0.012)),
        Paint()
          ..color = p.shadow
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.03),
      )
      ..drawRRect(frame, Paint()..color = p.tray)
      ..drawRRect(
        frame,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = p.trayEdge,
      );
    paintNeonBrackets(canvas, box, w, p, _glow);
  }

  @override
  void paintEmpty(Canvas canvas, Rect r, double radius) {
    final rr = RRect.fromRectAndRadius(
      r.deflate(r.width * 0.04),
      Radius.circular(radius),
    );
    canvas.drawRRect(rr, Paint()..color = p.empty);
    final tick = Paint()
      ..color = p.emptyEdge
      ..strokeWidth = math.max(1, r.width * 0.014)
      ..strokeCap = StrokeCap.round;
    final c = r.center;
    final k = r.width * 0.06;
    canvas
      ..drawLine(c - Offset(k, 0), c + Offset(k, 0), tick)
      ..drawLine(c - Offset(0, k), c + Offset(0, k), tick);
  }

  @override
  void paintTile(Canvas canvas, Rect r, double radius, TileLook t) {
    final w = r.width;
    final rr = RRect.fromRectAndRadius(r, Radius.circular(radius));
    final power = t.shorted ? p.danger : t.power;
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = Gradient.linear(r.topCenter, r.bottomCenter, [
          t.locked ? p.locked : p.tileBodies.first,
          t.locked ? p.locked : p.tileBodies.last,
        ]),
    );
    if (power != null) {
      canvas.drawRRect(
        rr,
        Paint()
          ..shader = Gradient.radial(r.center, w * 0.7, [
            power.withValues(alpha: 0.16 * _glow),
            power.withValues(alpha: 0),
          ]),
      );
    }
    // Glass sheen on the upper half.
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(r.left, r.top, r.right, r.top + w * 0.46),
        topLeft: Radius.circular(radius),
        topRight: Radius.circular(radius),
      ),
      Paint()
        ..shader = Gradient.linear(
          r.topCenter,
          r.topCenter + Offset(0, w * 0.46),
          [p.tileHighlight, p.tileHighlight.withValues(alpha: 0)],
        ),
    );
    canvas.drawRRect(
      rr.deflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, w * 0.012)
        ..color = power == null ? p.tileEdge : power.withValues(alpha: 0.7),
    );
    if (t.locked) _lockMarks(canvas, r, rr);
    if (t.type == TileType.empty) return;
    ConceptArt.rotated(canvas, r, t.angle, () => _tube(canvas, r, t, power));
    if (t.symbol != null && power != null) {
      canvas.drawPath(
        t.symbol!.path(r.topLeft + Offset(w * 0.16, w * 0.16), w * 0.06),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, w * 0.018)
          ..color = power,
      );
    }
  }

  void _tube(Canvas canvas, Rect r, TileLook t, Color? power) {
    final w = r.width;
    final cw = w * conductorFraction;
    final path = TraceGeometry.centreline(t.type, r, traceStyle);
    Paint stroke(Color c, double width) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round;
    if (power == null) {
      canvas
        ..drawPath(path, stroke(p.conductorIdle, cw))
        ..drawPath(path, stroke(p.groove, cw * 0.42));
    } else {
      final pulse = ConceptArt.wave(t.pulse);
      canvas
        ..drawPath(
          path,
          stroke(
            power.withValues(alpha: (0.45 + 0.25 * pulse) * _glow),
            cw * 3.4,
          )..maskFilter = MaskFilter.blur(BlurStyle.normal, cw * 1.3),
        )
        ..drawPath(path, stroke(power, cw))
        ..drawPath(
          path,
          stroke(
            p.conductorHot.withValues(alpha: dark ? 0.9 : 0.75),
            cw * 0.36,
          ),
        );
      _sparks.paint(
        canvas,
        r,
        t,
        traceStyle,
        conductorFraction * 0.7,
        p.conductorHot,
      );
    }
    final node = Paint()..color = power ?? p.tileBodies.first;
    final rim = stroke(power ?? p.conductorIdle, math.max(1, cw * 0.32));
    for (final port in TraceGeometry.ports(t.type, r)) {
      final at = port + (r.center - port) * 0.12;
      canvas
        ..drawCircle(at, cw * 0.62, node)
        ..drawCircle(at, cw * 0.62, rim);
    }
    if (TraceGeometry.hasJunction(t.type)) {
      canvas
        ..drawCircle(
          r.center,
          cw * 1.15,
          Paint()..color = power ?? p.tileBodies.first,
        )
        ..drawCircle(r.center, cw * 1.15, rim)
        ..drawCircle(
          r.center,
          cw * 0.45,
          Paint()..color = power == null ? p.conductorIdle : p.conductorHot,
        );
    }
  }

  void _lockMarks(Canvas canvas, Rect r, RRect rr) {
    final w = r.width;
    canvas
      ..save()
      ..clipRRect(rr);
    final hatch = Paint()
      ..color = p.lockedMark.withValues(alpha: 0.18)
      ..strokeWidth = math.max(1, w * 0.012);
    for (var x = r.left - w; x < r.right; x += w * 0.09) {
      canvas.drawLine(Offset(x, r.bottom), Offset(x + w, r.top), hatch);
    }
    canvas.restore();
    canvas.drawRRect(
      rr.deflate(w * 0.05),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, w * 0.014)
        ..color = p.lockedMark.withValues(alpha: 0.6),
    );
    _outline(
      canvas,
      r.topRight + Offset(-w * 0.17, w * 0.17),
      w * 0.2,
      Glyphs.icon(LabIcon.lock),
      p.lockedMark,
      lit: false,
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
    final paint = Paint()
      ..strokeWidth = width * 0.6
      ..strokeCap = StrokeCap.round
      ..color = power ?? p.conductorIdle;
    if (power != null) {
      canvas.drawLine(
        edge,
        device,
        Paint()
          ..strokeWidth = width * 2
          ..color = power.withValues(alpha: 0.5 * _glow)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 0.8),
      );
    }
    canvas.drawLine(edge, device, paint);
  }

  @override
  void paintDevice(Canvas canvas, Offset centre, double size, DeviceLook d) {
    final r = size / 2;
    final ring = switch (d.mood) {
      DeviceMood.wrong => p.danger,
      DeviceMood.off => p.housingShade,
      _ => d.channel,
    };
    if (d.lit) {
      final k = d.mood == DeviceMood.celebrate
          ? 1.0 + 0.12 * ConceptArt.wave(d.time)
          : 1.0;
      canvas.drawCircle(
        centre,
        r * k,
        Paint()
          ..color = d.channel.withValues(alpha: 0.35 * _glow)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.35),
      );
    }
    canvas
      ..drawCircle(
        centre,
        r * 0.92,
        Paint()..color = dark ? p.tray : p.tileBodies.first,
      )
      ..drawCircle(
        centre,
        r * 0.92,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, r * 0.07)
          ..color = ring,
      );
    final spin = d.lit ? d.time * 6 : 0.0;
    _outline(
      canvas,
      centre,
      size * 0.58,
      Glyphs.device(d.device, spin: spin),
      d.channel,
      lit: d.lit,
    );
    if (d.showBadge) {
      final b = centre + Offset(r * 0.7, r * 0.7);
      canvas
        ..drawCircle(
          b,
          r * 0.25,
          Paint()..color = dark ? p.backgroundBottom : p.tray,
        )
        ..drawCircle(
          b,
          r * 0.25,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1, r * 0.04)
            ..color = d.channel,
        )
        ..drawPath(d.symbol.path(b, r * 0.12), Paint()..color = d.channel);
    }
  }

  /// Line-art rendering: every shape is an outline; active parts fill and
  /// glow when lit.
  void _outline(
    Canvas canvas,
    Offset c,
    double size,
    List<GlyphPart> parts,
    Color tint, {
    required bool lit,
  }) {
    final line = math.max(1.4, size * 0.045);
    final idle = dark ? p.housing : p.housing.withValues(alpha: 0.85);
    if (lit) {
      ConceptArt.paintParts(
        canvas,
        c,
        size,
        parts.where((x) => x.role == GlyphRole.active).toList(),
        (_, k) {
          return Paint()
            ..color = tint.withValues(alpha: 0.8 * _glow)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, k * 0.25);
        },
      );
    }
    ConceptArt.paintParts(canvas, c, size, parts, (part, k) {
      if (part.isStroke) {
        return Paint()
          ..color = part.role == GlyphRole.active && lit ? tint : idle;
      }
      if (part.role == GlyphRole.active && lit) {
        return Paint()..color = ConceptArt.mix(tint, p.conductorHot, 0.2);
      }
      return Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = line
        ..strokeJoin = StrokeJoin.round
        ..color = switch (part.role) {
          GlyphRole.active => lit ? tint : p.glassOff,
          GlyphRole.housing =>
            lit ? ConceptArt.mix(tint, p.conductorHot, 0.55) : idle,
          GlyphRole.detail => lit ? tint.withValues(alpha: 0.8) : p.glassOff,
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
  }) => _outline(canvas, centre, size, parts, tint, lit: emphasis);
}
