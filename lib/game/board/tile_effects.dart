import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/board_style.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/game/board/tile_painter.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Short-lived feedback drawn over a tile, in screen orientation (logical
/// directions): the mechanical snap when a rotation lands, a flash on each
/// port that now connects, sparks where power first enters, and the zap of
/// a short circuit. Never part of the cached resting art.
final class TileEffects {
  double _snap = 0;
  double _flash = 0;
  double _spark = 0;
  Set<Direction> _flashDirs = const {};
  Set<Direction> _sparkDirs = const {};
  Color? _sparkColor;

  /// Scale bump of the mechanical snap (1 at rest).
  double get snapScale => 1 + 0.035 * math.sin(math.pi * _snap);

  /// A rotation landed: snap, and flash the ports in [links].
  void land(Set<Direction> links) {
    _snap = 1;
    _flashDirs = links;
    if (links.isNotEmpty) _flash = 1;
  }

  /// Power reached the tile through [inward] ports.
  void sparkAt(Set<Direction> inward, Color color) {
    if (inward.isEmpty) return;
    _sparkDirs = inward;
    _sparkColor = color;
    _spark = 1;
  }

  void update(double dt) {
    double fall(double v, Duration d) =>
        math.max(0, v - dt / (d.inMicroseconds / 1e6));
    _snap = fall(_snap, Motion.snap);
    _flash = fall(_flash, Motion.portFlash);
    _spark = fall(_spark, Motion.spark);
  }

  /// Paints the live effects on a tile of side [s].
  void paint(
    Canvas canvas,
    double s, {
    required BoardStyle style,
    required bool shorted,
    required double time,
  }) {
    final w = TilePainter.trackWidth(s);
    if (_flash > 0) {
      final glow = Paint()
        ..color = style.poweredCore.withValues(alpha: 0.9 * _flash)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.7;
      for (final d in _flashDirs) {
        final at = _edge(s, d);
        final along = Offset(d.rowDelta.toDouble(), d.colDelta.toDouble());
        canvas.drawLine(at - along * (w * 1.3), at + along * (w * 1.3), glow);
      }
    }
    final sparkColor = _sparkColor;
    if (_spark > 0 && sparkColor != null) {
      final p = Paint()
        ..color = sparkColor.withValues(alpha: _spark)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = math.max(1, w * 0.22);
      final reach = s * 0.16 * (1 - _spark * 0.6);
      for (final d in _sparkDirs) {
        final at = _edge(s, d);
        final inward = Offset(-d.colDelta.toDouble(), -d.rowDelta.toDouble());
        for (final a in [-0.9, -0.45, 0.0, 0.45, 0.9]) {
          final dir = Offset(
            inward.dx * math.cos(a) - inward.dy * math.sin(a),
            inward.dx * math.sin(a) + inward.dy * math.cos(a),
          );
          canvas.drawLine(at + dir * (reach * 0.35), at + dir * reach, p);
        }
      }
    }
    if (shorted) _zap(canvas, s, style, time);
  }

  /// A jagged arc at the centre of a shorted tile, flickering.
  void _zap(Canvas canvas, double s, BoardStyle style, double time) {
    final on = (math.sin(time * 18) + 1) / 2;
    if (on < 0.35) return;
    final c = Offset(s / 2, s / 2);
    final u = s * 0.06;
    final path = Path()
      ..moveTo(c.dx - u * 1.6, c.dy - u)
      ..lineTo(c.dx - u * 0.2, c.dy - u * 0.1)
      ..lineTo(c.dx - u * 0.6, c.dy + u * 0.5)
      ..lineTo(c.dx + u * 1.6, c.dy + u * 1.2);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, s * 0.03)
        ..strokeJoin = StrokeJoin.miter
        ..color = style.danger.withValues(alpha: on),
    );
  }

  static Offset _edge(double s, Direction d) =>
      Offset(s / 2 + d.colDelta * s / 2, s / 2 + d.rowDelta * s / 2);
}
