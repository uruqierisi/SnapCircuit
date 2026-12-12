import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/board_style.dart';
import 'package:snap_circuit/game/board/tile_painter.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Energy beads travelling along one tile's powered conductor. Per-tile
/// state caches what would otherwise be rebuilt every frame: the corner's
/// path metric and the flow directions mapped into base orientation.
final class TilePulses {
  final Paint _paint = Paint();
  PathMetric? _corner;
  double _cornerSize = -1;

  int _quarter = -1;
  Set<Direction>? _outwardKey;
  Set<Direction>? _inwardKey;
  Set<Direction> _outward = const {};
  Set<Direction> _inward = const {};

  /// Paints the beads for a tile of side [s] whose art is rotated by
  /// [quarter] clockwise quarter turns. [outward] and [inward] are logical
  /// (screen) directions; [phase] runs 0→1 once per tile length.
  void paint(
    Canvas canvas,
    double s, {
    required TileType type,
    required BoardStyle style,
    required Set<Direction> outward,
    required Set<Direction> inward,
    required int quarter,
    required double phase,
    required double level,
  }) {
    if (level <= 0 || (outward.isEmpty && inward.isEmpty)) return;
    _mapDirections(outward, inward, quarter);
    final radius = TilePainter.trackWidth(s) * 0.34;
    void bead(Offset at, double t) {
      // Beads fade in and out at the tile edges for a seamless stream.
      final a = math.sin(math.pi * t.clamp(0.0, 1.0));
      canvas.drawCircle(
        at,
        radius * (0.7 + 0.3 * a),
        _paint
          ..color = style.poweredCore.withValues(
            alpha: level * (0.35 + 0.65 * a),
          ),
      );
    }

    if (type == TileType.corner) {
      // One path N→E in base orientation.
      final metric = _cornerMetric(s);
      final reverse =
          _outward.contains(Direction.north) ||
          _inward.contains(Direction.east);
      final t = reverse ? 1 - phase : phase;
      final at = metric?.getTangentForOffset(metric.length * t)?.position;
      if (at != null) bead(at, phase);
      return;
    }
    final c = Offset(s / 2, s / 2);
    if (phase < 0.5) {
      final f = 1 - phase * 2;
      for (final d in _inward) {
        bead(c + Offset(d.colDelta * s / 2 * f, d.rowDelta * s / 2 * f), phase);
      }
    } else {
      final f = (phase - 0.5) * 2;
      for (final d in _outward) {
        bead(c + Offset(d.colDelta * s / 2 * f, d.rowDelta * s / 2 * f), phase);
      }
    }
  }

  /// Logical directions back into the base orientation (a straight may sit
  /// at 180° for orientation 0). Recomputed only when the inputs change.
  void _mapDirections(
    Set<Direction> outward,
    Set<Direction> inward,
    int quarter,
  ) {
    if (quarter == _quarter &&
        identical(outward, _outwardKey) &&
        identical(inward, _inwardKey)) {
      return;
    }
    final back = (4 - quarter) % 4;
    _quarter = quarter;
    _outwardKey = outward;
    _inwardKey = inward;
    _outward = {for (final d in outward) d.rotatedClockwise(back)};
    _inward = {for (final d in inward) d.rotatedClockwise(back)};
  }

  PathMetric? _cornerMetric(double s) {
    if (s != _cornerSize) {
      _cornerSize = s;
      // computeMetrics is single-pass: read it through one iterator.
      final it = TilePainter.conduitPaths(
        TileType.corner,
        s,
      ).single.computeMetrics().iterator;
      _corner = it.moveNext() ? it.current : null;
    }
    return _corner;
  }
}
