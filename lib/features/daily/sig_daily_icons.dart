import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// Daily-system icons in the Concept D style (unit space, −1…1).
abstract final class SigDailyIcons {
  /// A power cell wrapped like a gift: the daily reward.
  static void gift(Canvas c, SignaturePalette p) {
    final ink = SigInk(c, p);
    ink
      ..solid(SigInk.rr(-0.78, -0.3, 1.56, 1.1, 0.16), p.accent, outline: 0.06)
      ..solid(SigInk.rr(-0.9, -0.56, 1.8, 0.4, 0.12), p.accent, outline: 0.06);
    final ribbon = Paint()..color = p.coin;
    c
      ..drawRect(const Rect.fromLTWH(-0.14, -0.56, 0.28, 1.36), ribbon)
      ..drawPath(
        SigInk.poly(const [
          Offset(0, -0.56),
          Offset(-0.5, -0.92),
          Offset(-0.56, -0.62),
        ]),
        ribbon,
      )
      ..drawPath(
        SigInk.poly(const [
          Offset(0, -0.56),
          Offset(0.5, -0.92),
          Offset(0.56, -0.62),
        ]),
        ribbon,
      );
    ink.streak(const Offset(-0.62, -0.46), const Offset(-0.36, -0.46));
  }

  /// A collected-step tick in [colour].
  static void check(Canvas c, Color colour) {
    c.drawPath(
      Path()
        ..moveTo(-0.62, 0.02)
        ..lineTo(-0.18, 0.46)
        ..lineTo(0.66, -0.44),
      Paint()
        ..color = colour
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.26
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  /// A voltage bolt; [lit] 0 is an engraved, unlit slot.
  static void bolt(Canvas c, SignaturePalette p, {double lit = 1}) {
    final path = SigIcons.bolt(0.92);
    if (lit <= 0) {
      c.drawPath(path, SigInk(c, p).line(p.textMuted, 0.09));
      return;
    }
    final ink = SigInk(c, p)..glow(Offset.zero, 0.95, p.coin, 0.5 * lit);
    ink.solid(path, SigInk.mix(p.glassOff, p.coin, lit), outline: 0.06);
  }

  /// The Power Spin rotor: a geared wheel with a brush pointer.
  static void rotor(Canvas c, SignaturePalette p) {
    final ink = SigInk(c, p)..solid(SigInk.circle(0, 0.06, 0.84), p.gold);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final path = Path()
        ..moveTo(0, 0.06)
        ..arcTo(
          Rect.fromCircle(center: const Offset(0, 0.06), radius: 0.68),
          a,
          math.pi / 4,
          false,
        )
        ..close();
      c.drawPath(
        path,
        Paint()..color = i.isEven ? p.surfaceHigh : p.energyOf(0),
      );
    }
    ink.solid(SigInk.circle(0, 0.06, 0.2), p.gold);
    ink.solid(
      SigInk.poly(const [
        Offset(-0.18, -0.96),
        Offset(0.18, -0.96),
        Offset(0, -0.6),
      ]),
      p.coinShade,
      outline: 0.05,
    );
  }
}
