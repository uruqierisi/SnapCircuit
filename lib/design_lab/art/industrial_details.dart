import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/concepts/concept_palette.dart';

/// A machine screw with a hex socket.
void industrialScrew(Canvas canvas, ConceptPalette p, Offset c, double r) {
  canvas.drawCircle(
    c,
    r,
    Paint()
      ..shader = Gradient.linear(c - Offset(r, r), c + Offset(r, r), [
        p.housing,
        p.housingShade,
      ]),
  );
  final hex = Path();
  for (var i = 0; i < 6; i++) {
    final a = i * math.pi / 3;
    final o = c + Offset(math.cos(a), math.sin(a)) * r * 0.5;
    i == 0 ? hex.moveTo(o.dx, o.dy) : hex.lineTo(o.dx, o.dy);
  }
  canvas.drawPath(hex..close(), Paint()..color = p.trayEdge);
}

/// Locked: hazard band on top plus four rivets.
void industrialLockMarks(Canvas canvas, ConceptPalette p, Rect r, RRect rr) {
  final w = r.width;
  canvas
    ..save()
    ..clipRRect(rr);
  final band = Rect.fromLTWH(r.left, r.top, w, w * 0.13);
  canvas.drawRect(band, Paint()..color = p.trayEdge);
  final stripe = Paint()..color = p.lockedMark;
  for (var x = r.left - w * 0.2; x < r.right; x += w * 0.16) {
    canvas.drawPath(
      Path()
        ..moveTo(x, band.bottom)
        ..lineTo(x + w * 0.08, band.bottom)
        ..lineTo(x + w * 0.08 + band.height, band.top)
        ..lineTo(x + band.height, band.top)
        ..close(),
      stripe,
    );
  }
  canvas.restore();
  final inset = w * 0.1;
  for (final c in [
    Offset(r.left + inset, r.bottom - inset),
    Offset(r.right - inset, r.bottom - inset),
    Offset(r.left + inset, r.top + w * 0.22),
    Offset(r.right - inset, r.top + w * 0.22),
  ]) {
    industrialScrew(canvas, p, c, w * 0.042);
  }
}
