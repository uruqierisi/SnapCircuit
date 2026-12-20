import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// Concept D booster tools: five illustrated objects in one perspective
/// (top light, a little three-quarter tilt), each with its own colour.
abstract final class SigBoosterArt {
  /// Signature colour of each tool (a material colour, not a channel).
  static Color colourOf(BoosterType b, SignaturePalette p) => switch (b) {
    BoosterType.hammer => p.materials[5],
    BoosterType.hint => p.materials[4],
    BoosterType.freeTurn => p.materials[0],
    BoosterType.undo => p.materials[2],
    BoosterType.shuffle => p.materials[3],
  };

  /// What [paint] depends on (for `SigArt.look`): the illustrated tool
  /// at rest does not move, so it repaints only when its state changes.
  static Object look(
    SignaturePalette p,
    BoosterType b, {
    double active = 0,
    double time = 0,
  }) => boosterRasters.of(b) != null && active == 0
      ? (p, b, boosterRasters.of(b))
      : (p, b, active, time);

  static void paint(
    Canvas c,
    SignaturePalette p,
    BoosterType b, {
    double active = 0,
    double time = 0,
  }) {
    final image = boosterRasters.of(b);
    if (image != null) {
      _illustrated(c, image, active, time);
      return;
    }
    switch (b) {
      case BoosterType.hammer:
        _hammer(c, p, active, time);
      case BoosterType.hint:
        _hint(c, p, active, time);
      case BoosterType.freeTurn:
        _freeTurn(c, p, active, time);
      case BoosterType.undo:
        _undo(c, p, active, time);
      case BoosterType.shuffle:
        _shuffle(c, p, active, time);
    }
  }

  /// The illustrated tool (Phase 18.6, D-074) in the unit box; while the
  /// booster is armed it rocks and grows a little.
  static void _illustrated(Canvas c, Image image, double active, double time) {
    c
      ..save()
      ..rotate(0.09 * active * math.sin(time * 7))
      ..scale(1.08 + 0.06 * active);
    c.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      const Rect.fromLTRB(-1, -1, 1, 1),
      Paint()..filterQuality = FilterQuality.medium,
    );
    c.restore();
  }

  /// Hammer: a red steel head on an amber grip, tilted to strike.
  static void _hammer(
    Canvas c,
    SignaturePalette p,
    double active,
    double time,
  ) {
    final ink = SigInk(c, p);
    final swing = active > 0 ? -0.25 * math.sin(time * 9).abs() * active : 0.0;
    c
      ..save()
      ..rotate(-0.6 + swing);
    ink
      ..solid(
        SigInk.rr(-0.13, -0.3, 0.26, 1.22, 0.12),
        p.materials[1],
        outline: 0.06,
      )
      ..solid(
        SigInk.rr(-0.16, 0.58, 0.32, 0.36, 0.1),
        SigInk.mix(p.materials[1], p.groove, 0.35),
        outline: 0.06,
      )
      ..solid(
        SigInk.rr(-0.72, -0.82, 1.44, 0.6, 0.16),
        p.materials[5],
        outline: 0.07,
      )
      ..solid(
        SigInk.rr(-0.8, -0.74, 0.22, 0.44, 0.07),
        SigInk.mix(p.materials[5], p.groove, 0.35),
        outline: 0.05,
      )
      ..streak(
        const Offset(-0.5, -0.7),
        const Offset(0.4, -0.7),
        width: 0.1,
        alpha: 0.55,
      );
    c.restore();
  }

  /// Hint: a gold lens with a sparkle: "look here".
  static void _hint(Canvas c, SignaturePalette p, double active, double time) {
    final ink = SigInk(c, p);
    ink
      ..glow(const Offset(-0.15, -0.15), 1.2, p.hint, 0.35 + 0.4 * active)
      ..solid(
        SigInk.rr(
          0.28,
          0.3,
          0.26,
          0.74,
          0.12,
        ).transform(_rotAbout(-0.78, const Offset(0.41, 0.67))),
        SigInk.mix(p.materials[4], p.groove, 0.3),
        outline: 0.06,
      )
      ..solid(SigInk.circle(-0.15, -0.15, 0.66), p.materials[4], outline: 0.07);
    c.drawCircle(
      const Offset(-0.15, -0.15),
      0.46,
      Paint()..color = SigInk.mix(p.glassOff, p.hint, 0.25 + 0.5 * active),
    );
    final twinkle = 0.8 + 0.2 * math.sin(time * 6);
    c.drawPath(
      SigInk.star(0.3 * twinkle, 0.1).shift(const Offset(-0.15, -0.15)),
      Paint()..color = p.core,
    );
    ink.streak(
      const Offset(-0.42, -0.4),
      const Offset(-0.3, -0.5),
      width: 0.08,
      alpha: 0.7,
    );
  }

  /// Free Turn: a blue tile token wrapped by a turning arrow.
  static void _freeTurn(
    Canvas c,
    SignaturePalette p,
    double active,
    double time,
  ) {
    final ink = SigInk(c, p);
    final blue = p.materials[0];
    c
      ..save()
      ..rotate(active * time * 3);
    ink.solid(SigInk.rr(-0.46, -0.46, 0.92, 0.92, 0.12), blue, outline: 0.06);
    c.drawLine(
      const Offset(0, -0.46),
      const Offset(0, 0.46),
      ink.line(p.inlay, 0.14),
    );
    c.restore();
    final arc = Rect.fromCircle(center: Offset.zero, radius: 0.8);
    c.drawArc(
      arc,
      -math.pi * 0.95,
      math.pi * 1.25,
      false,
      ink.line(SigInk.mix(blue, p.groove, 0.45), 0.24),
    );
    c.drawArc(
      arc,
      -math.pi * 0.95,
      math.pi * 1.25,
      false,
      ink.line(SigInk.mix(blue, p.core, 0.55), 0.13),
    );
    const end = -math.pi * 0.95 + math.pi * 1.25;
    final tip = Offset(0.8 * math.cos(end), 0.8 * math.sin(end));
    final dir = Offset(-math.sin(end), math.cos(end));
    final side = Offset(dir.dy, -dir.dx);
    c.drawPath(
      SigInk.poly([tip + dir * 0.3, tip + side * 0.24, tip - side * 0.24]),
      Paint()..color = SigInk.mix(blue, p.core, 0.55),
    );
  }

  /// Undo: a violet chunky back-arrow.
  static void _undo(Canvas c, SignaturePalette p, double active, double time) {
    final ink = SigInk(c, p);
    final violet = p.materials[2];
    final shift = active > 0 ? -0.08 * math.sin(time * 8).abs() * active : 0.0;
    c
      ..save()
      ..translate(shift, 0);
    final hook = Path()
      ..moveTo(-0.3, -0.36)
      ..lineTo(0.22, -0.36)
      ..arcToPoint(
        const Offset(0.22, 0.66),
        radius: const Radius.circular(0.51),
      )
      ..lineTo(-0.22, 0.66);
    c
      ..drawPath(
        hook.shift(const Offset(0, 0.07)),
        ink.line(SigInk.mix(violet, p.groove, 0.55), 0.34),
      )
      ..drawPath(hook, ink.line(violet, 0.34))
      ..drawPath(hook, ink.line(SigInk.mix(violet, p.core, 0.35), 0.1));
    ink.solid(
      SigInk.poly([
        const Offset(-0.86, -0.36),
        const Offset(-0.22, -0.84),
        const Offset(-0.22, 0.12),
      ]),
      violet,
      outline: 0.06,
    );
    c.restore();
  }

  /// Shuffle: two green crossing arrows.
  static void _shuffle(
    Canvas c,
    SignaturePalette p,
    double active,
    double time,
  ) {
    final ink = SigInk(c, p);
    final green = p.materials[3];
    final wobble = active * 0.12 * math.sin(time * 10);
    for (final (y0, y1, phase) in [(-0.5, 0.5, 1.0), (0.5, -0.5, -1.0)]) {
      final path = Path()
        ..moveTo(-0.82, y0)
        ..cubicTo(-0.2, y0, 0.0, y1, 0.48, y1 + wobble * phase);
      c
        ..drawPath(
          path.shift(const Offset(0, 0.07)),
          ink.line(SigInk.mix(green, p.groove, 0.55), 0.26),
        )
        ..drawPath(path, ink.line(green, 0.26))
        ..drawPath(path, ink.line(SigInk.mix(green, p.core, 0.4), 0.08));
      final tip = Offset(0.88, y1 + wobble * phase);
      ink.solid(
        SigInk.poly([
          tip,
          tip + const Offset(-0.42, -0.3),
          tip + const Offset(-0.42, 0.3),
        ]),
        green,
        outline: 0.05,
      );
    }
  }

  /// Coin price tag drawn inside a booster slot: a coin and nothing else;
  /// the number is a widget so it stays crisp and accessible.
  static void priceCoin(Canvas c, SignaturePalette p) => SigIcons.coin(c, p);

  static Float64List _rotAbout(double a, Offset o) {
    final cs = math.cos(a);
    final sn = math.sin(a);
    final tx = o.dx - cs * o.dx + sn * o.dy;
    final ty = o.dy - sn * o.dx - cs * o.dy;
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
      tx,
      ty,
      0,
      1,
    ]);
  }
}
