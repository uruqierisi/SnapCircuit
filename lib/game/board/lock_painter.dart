import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/board_style.dart';

/// The padlock plate drawn over a locked tile (V5 reference, original art).
abstract final class LockPainter {
  /// Padlock plate over a locked tile (V5): plate, screws and glyph.
  static void paint(Canvas canvas, double s, BoardStyle style) {
    final plate = Rect.fromCenter(
      center: Offset(s / 2, s / 2),
      width: s * 0.46,
      height: s * 0.46,
    );
    final r = Radius.circular(s * 0.07);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(plate.shift(Offset(0, s * 0.02)), r),
        Paint()..color = style.well.withValues(alpha: 0.5),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(plate, r),
        Paint()..color = style.lockPlate,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(plate.deflate(s * 0.012), r),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, s * 0.012)
          ..color = style.lockGlyph.withValues(alpha: 0.22),
      );
    final screw = Paint()..color = style.lockGlyph.withValues(alpha: 0.55);
    for (final p in [
      plate.topLeft + Offset(s * 0.05, s * 0.05),
      plate.topRight + Offset(-s * 0.05, s * 0.05),
      plate.bottomLeft + Offset(s * 0.05, -s * 0.05),
      plate.bottomRight + Offset(-s * 0.05, -s * 0.05),
    ]) {
      canvas.drawCircle(p, s * 0.014, screw);
    }
    final glyph = Paint()..color = style.lockGlyph;
    final body = Rect.fromCenter(
      center: Offset(s / 2, s * 0.545),
      width: s * 0.2,
      height: s * 0.15,
    );
    canvas
      ..drawArc(
        Rect.fromCenter(
          center: Offset(s / 2, s * 0.47),
          width: s * 0.13,
          height: s * 0.15,
        ),
        math.pi,
        math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.03
          ..color = style.lockGlyph,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(body, Radius.circular(s * 0.025)),
        glyph,
      )
      ..drawCircle(
        Offset(s / 2, s * 0.535),
        s * 0.018,
        Paint()..color = style.lockPlate,
      );
  }
}
