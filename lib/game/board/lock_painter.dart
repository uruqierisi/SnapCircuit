import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/board_style.dart';

/// The compact padlock badge in a locked tile's corner. It never covers the
/// conductor, so the fixed orientation always stays readable.
abstract final class LockPainter {
  /// Badge size, per tile.
  static const double badgeFraction = 0.24;

  /// Paints the badge on a tile of side [s]. [nudge] (0..1) tilts the
  /// shackle during the refusal shake.
  static void paint(
    Canvas canvas,
    double s,
    BoardStyle style, {
    double nudge = 0,
  }) {
    final b = s * badgeFraction;
    final plate = RRect.fromRectAndRadius(
      Rect.fromLTWH(s - b - s * 0.06, s * 0.06, b, b),
      Radius.circular(b * 0.26),
    );
    final c = plate.center;
    canvas
      ..drawRRect(
        plate.shift(Offset(0, b * 0.06)),
        Paint()..color = style.well.withValues(alpha: 0.45),
      )
      ..drawRRect(plate, Paint()..color = style.lockPlate);
    final u = b / 10;
    final glyph = Paint()..color = style.lockGlyph;
    // Body.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: c + Offset(0, u * 1.1),
          width: u * 5.2,
          height: u * 3.8,
        ),
        Radius.circular(u * 0.8),
      ),
      glyph,
    );
    // Shackle, lifted slightly while refusing.
    final lift = nudge * u * 0.8;
    canvas.drawArc(
      Rect.fromCenter(
        center: c + Offset(0, -u * 0.9 - lift),
        width: u * 3.4,
        height: u * 3.6,
      ),
      math.pi,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, u * 0.9)
        ..color = style.lockGlyph,
    );
    canvas.drawCircle(
      c + Offset(0, u * 1.0),
      u * 0.55,
      Paint()..color = style.lockPlate,
    );
  }
}
