import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// Concept D HUD objects: heart, coin, star, gear, pause, lock, bolt.
/// Each is a small illustrated object (body, shade, highlight, outline),
/// not a flat icon.
abstract final class SigIcons {
  /// A heart. [crack] 0…1 splits it and drains its energy (a life being
  /// consumed); [empty] draws the hollow socket of a spent life.
  static void heart(
    Canvas c,
    SignaturePalette p, {
    double crack = 0,
    bool empty = false,
  }) {
    final ink = SigInk(c, p);
    final shape = SigInk.heart();
    if (empty) {
      c
        ..drawPath(
          shape,
          Paint()..color = p.dark ? p.surfaceHigh : p.surfaceEdge,
        )
        ..drawPath(shape, ink.line(p.textMuted.withValues(alpha: 0.6), 0.1));
      return;
    }
    if (crack <= 0) {
      ink
        ..solid(shape, p.heart, outline: 0.08)
        ..streak(
          const Offset(-0.58, -0.42),
          const Offset(-0.36, -0.62),
          width: 0.16,
          alpha: 0.7,
        );
      return;
    }
    // Phase 18F §17: the heart first contracts, then breaks with a short
    // release of energy, and its halves drift apart and lose colour.
    final squeeze = heartSqueeze(crack);
    final k = heartBreak(crack);
    c
      ..save()
      ..scale(squeeze);
    if (k <= 0) {
      ink.solid(shape, p.heart, outline: 0.08);
      c.restore();
      return;
    }
    _heartBreak(c, p, ink, shape, k);
    c.restore();
  }

  /// When the heart's contraction ends, as a share of the heart-loss time.
  static const double heartContract = 0.22;

  /// Scale of a losing heart: it tightens to 86 % before it breaks, then
  /// relaxes as the halves separate.
  static double heartSqueeze(double t) => t < heartContract
      ? 1 - 0.14 * math.sin(t / heartContract * math.pi / 2)
      : 0.86 + 0.14 * heartBreak(t);

  /// How far the break has gone (0 while the heart contracts, 1 at the end).
  static double heartBreak(double t) =>
      ((t - heartContract) / (1 - heartContract)).clamp(0.0, 1.0);

  static void _heartBreak(
    Canvas c,
    SignaturePalette p,
    SigInk ink,
    Path shape,
    double crack,
  ) {
    final drain = Color.lerp(p.heart, p.shellShade, crack) ?? p.heart;
    final fracture = Path()
      ..moveTo(0, -0.5)
      ..lineTo(-0.12, -0.18)
      ..lineTo(0.1, 0.08)
      ..lineTo(-0.08, 0.36)
      ..lineTo(0, 0.86);
    final left = Path.combine(
      PathOperation.intersect,
      shape,
      _side(fracture, -1),
    );
    final right = Path.combine(
      PathOperation.intersect,
      shape,
      _side(fracture, 1),
    );
    final gap = 0.18 * crack;
    for (final (half, dir) in [(left, -1.0), (right, 1.0)]) {
      c
        ..save()
        ..translate(dir * gap, gap * 0.6)
        ..rotate(dir * 0.22 * crack);
      ink.solid(half, drain, outline: 0.08);
      c.restore();
    }
    c.drawPath(fracture, ink.line(p.core.withValues(alpha: 1 - crack), 0.06));
    // The energy release: six short sparks fly out of the fracture.
    const release = 0.6;
    if (crack >= release) return;
    final e = crack / release;
    final spark = ink.line(p.core.withValues(alpha: 1 - e), 0.05);
    for (var i = 0; i < 6; i++) {
      final a = -math.pi / 2 + i * math.pi / 3 + 0.3;
      final from = 0.25 + 0.75 * e;
      final to = from + 0.28 * (1 - e);
      c.drawLine(
        Offset(math.cos(a) * from, 0.1 + math.sin(a) * from),
        Offset(math.cos(a) * to, 0.1 + math.sin(a) * to),
        spark,
      );
    }
  }

  static Path _side(Path fracture, double dir) {
    final m = fracture.computeMetrics().first;
    final pts = [
      for (var i = 0; i <= 8; i++)
        m.getTangentForOffset(m.length * i / 8)?.position ?? Offset.zero,
    ];
    return SigInk.poly([...pts, Offset(dir * 1.2, 1), Offset(dir * 1.2, -1)]);
  }

  /// A thick gold coin with an embossed bolt; [spin] 0…1 turns it edge-on.
  static void coin(Canvas c, SignaturePalette p, {double spin = 0}) {
    final ink = SigInk(c, p);
    final squash = math.cos(spin * math.pi).abs().clamp(0.12, 1.0);
    c
      ..save()
      ..scale(squash, 1);
    c.drawOval(
      Rect.fromCircle(center: const Offset(0, 0.1), radius: 0.92),
      Paint()..color = p.coinShade,
    );
    ink.solid(SigInk.circle(0, 0, 0.92), p.coin, outline: 0.07, light: 0.4);
    c.drawCircle(
      Offset.zero,
      0.66,
      ink.line(SigInk.mix(p.coin, p.coinShade, 0.55), 0.08),
    );
    c.drawPath(
      bolt(0.62),
      Paint()..color = SigInk.mix(p.coin, p.coinShade, 0.7),
    );
    ink.streak(
      const Offset(-0.5, -0.46),
      const Offset(-0.22, -0.7),
      width: 0.13,
      alpha: 0.75,
    );
    c.restore();
  }

  /// A five-point star; [fill] 0 is an engraved empty slot.
  static void star(Canvas c, SignaturePalette p, {double fill = 1}) {
    final ink = SigInk(c, p);
    final shape = SigInk.star(0.98, 0.46, dy: 0.06);
    if (fill <= 0) {
      c
        ..drawPath(
          shape,
          Paint()..color = p.dark ? p.surfaceHigh : p.surfaceEdge,
        )
        ..drawPath(shape, ink.line(p.textMuted.withValues(alpha: 0.6), 0.07));
      return;
    }
    ink
      ..glow(Offset.zero, 1.4, p.gold, 0.6 * fill)
      ..solid(shape, p.gold, outline: 0.07, light: 0.45);
    c.drawPath(
      SigInk.star(0.5, 0.24, dy: 0.06),
      Paint()..color = SigInk.mix(p.gold, p.core, 0.45),
    );
    ink.streak(
      const Offset(-0.3, -0.3),
      const Offset(-0.12, -0.56),
      width: 0.1,
      alpha: 0.8,
    );
  }

  /// A solid arrow pointing right, in the unit square (drawn, so it never
  /// depends on the Material icon font).
  static Path arrowRight() => SigInk.poly(const [
    Offset(-0.9, -0.22),
    Offset(0.15, -0.22),
    Offset(0.15, -0.65),
    Offset(0.95, 0),
    Offset(0.15, 0.65),
    Offset(0.15, 0.22),
    Offset(-0.9, 0.22),
  ]);

  /// The lightning bolt, centred, scaled to [k].
  static Path bolt(double k) => SigInk.poly([
    Offset(0.12 * k, -1.0 * k),
    Offset(-0.55 * k, 0.12 * k),
    Offset(-0.05 * k, 0.12 * k),
    Offset(-0.16 * k, 1.0 * k),
    Offset(0.55 * k, -0.18 * k),
    Offset(0.05 * k, -0.18 * k),
  ]);

  static void gear(Canvas c, SignaturePalette p, Color colour) {
    final teeth = Path();
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      teeth.addPath(
        SigInk.rr(-0.17, -0.92, 0.34, 0.4, 0.08),
        Offset.zero,
        matrix4: _rot(a),
      );
    }
    final body = Path.combine(
      PathOperation.union,
      teeth,
      SigInk.circle(0, 0, 0.66),
    );
    final shape = Path.combine(
      PathOperation.difference,
      body,
      SigInk.circle(0, 0, 0.26),
    );
    c.drawPath(shape, Paint()..color = colour);
  }

  static void pause(Canvas c, Color colour) {
    final paint = Paint()..color = colour;
    c
      ..drawRRect(
        RRect.fromLTRBR(-0.5, -0.62, -0.14, 0.62, const Radius.circular(0.1)),
        paint,
      )
      ..drawRRect(
        RRect.fromLTRBR(0.14, -0.62, 0.5, 0.62, const Radius.circular(0.1)),
        paint,
      );
  }

  /// Replay: an open loop (about 300°) ending in a solid arrowhead.
  static void replay(Canvas c, Color colour) {
    const start = -math.pi / 2 + 0.55;
    const sweep = 2 * math.pi - 1.1;
    c.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: 0.62),
      start,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.24
        ..strokeCap = StrokeCap.round
        ..color = colour,
    );
    // Arrowhead at the loop's start, pointing along the turn.
    final tip = Offset(math.cos(start) * 0.62, math.sin(start) * 0.62);
    final along = Offset(-math.sin(start), math.cos(start));
    final out = Offset(math.cos(start), math.sin(start));
    c.drawPath(
      SigInk.poly([
        tip - along * 0.42,
        tip + out * 0.36 + along * 0.08,
        tip - out * 0.36 + along * 0.08,
      ]),
      Paint()..color = colour,
    );
  }

  static void lock(Canvas c, SignaturePalette p, Color colour) {
    c
      ..drawPath(
        Path()
          ..addArc(
            Rect.fromCircle(center: const Offset(0, -0.2), radius: 0.4),
            math.pi,
            math.pi,
          )
          ..moveTo(-0.4, -0.2)
          ..lineTo(-0.4, 0.05)
          ..moveTo(0.4, -0.2)
          ..lineTo(0.4, 0.05),
        SigInk(c, p).line(colour, 0.16),
      )
      ..drawRRect(
        RRect.fromLTRBR(-0.66, -0.02, 0.66, 0.9, const Radius.circular(0.18)),
        Paint()..color = colour,
      )
      ..drawCircle(const Offset(0, 0.38), 0.12, Paint()..color = p.tray);
  }

  static Float64List _rot(double a) {
    final cs = math.cos(a);
    final sn = math.sin(a);
    return Float64List.fromList([
      cs,
      sn,
      0,
      0,
      -sn,
      cs,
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
}
