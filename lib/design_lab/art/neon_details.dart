import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/concepts/concept_palette.dart';
import 'package:snap_circuit/design_lab/art/concept_art.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// HUD-style corner brackets around the board, in the brand accent.
void paintNeonBrackets(
  Canvas canvas,
  Rect box,
  double w,
  ConceptPalette p,
  double glow,
) {
  // Corner brackets in the brand accent.
  final arm = w * 0.075;
  final o = w * 0.012;
  final bracket = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(2, w * 0.007)
    ..strokeCap = StrokeCap.round
    ..color = p.accent;
  for (final (corner, sx, sy) in [
    (box.topLeft, 1.0, 1.0),
    (box.topRight, -1.0, 1.0),
    (box.bottomLeft, 1.0, -1.0),
    (box.bottomRight, -1.0, -1.0),
  ]) {
    final c = corner + Offset(-sx * o, -sy * o);
    final path = Path()
      ..moveTo(c.dx, c.dy + sy * arm)
      ..lineTo(c.dx, c.dy)
      ..lineTo(c.dx + sx * arm, c.dy);
    canvas
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = bracket.strokeWidth * 3
          ..color = p.accent.withValues(alpha: 0.35 * glow)
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            bracket.strokeWidth * 1.5,
          ),
      )
      ..drawPath(path, bracket);
  }
}

/// Travelling sparks on powered tubes. Path metrics are cached per tile
/// type and size in tile-local space.
final class NeonSparks {
  final Map<(TileType, int), List<PathMetric>> _metrics = {};

  /// A short bright segment riding along every powered tube.
  void paint(
    Canvas canvas,
    Rect r,
    TileLook t,
    TraceStyle traceStyle,
    double width,
    Color colour,
  ) {
    final key = (t.type, r.width.round());
    final local = Rect.fromLTWH(0, 0, r.width, r.height);
    final metrics = _metrics[key] ??= TraceGeometry.centreline(
      t.type,
      local,
      traceStyle,
    ).computeMetrics().toList();
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r.width * width
      ..color = colour
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r.width * 0.012);
    // Metrics are cached per tile size in local space: shift to this tile.
    canvas
      ..save()
      ..translate(r.left, r.top);
    for (final m in metrics) {
      final at = (t.pulse % 1) * m.length;
      final seg = m.extractPath(at, math.min(m.length, at + m.length * 0.22));
      canvas.drawPath(seg, paint);
    }
    canvas.restore();
  }
}
