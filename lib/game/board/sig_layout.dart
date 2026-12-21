import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Board geometry of Concept D.
///
/// The frame is as wide as the screen allows, up to
/// [SigGeometry.boardWidth]. Devices are seated on the frame edge; when
/// devices sit beside the board they shrink (down to
/// [SigGeometry.deviceMin]) before the board does, so the board stays the
/// dominant element. Every device on a board shares one size. The
/// assembly is centred in a board area of fixed size, so ordinary play
/// never moves it.
final class SigLayout {
  SigLayout._({
    required this.rows,
    required this.cols,
    required this.tile,
    required this.device,
    required this.frame,
    required this.assembly,
    required this.width,
  });

  factory SigLayout.fit({
    required double width,
    required double height,
    required int rows,
    required int cols,
    Set<Direction> sides = const {},
    double align = 0.5,
  }) {
    if (rows < 1 || cols < 1) throw ArgumentError('empty board');
    if (width <= 0 || height <= 0) {
      return SigLayout._(
        rows: rows,
        cols: cols,
        tile: 0,
        device: 0,
        frame: Rect.zero,
        assembly: Rect.zero,
        width: width,
      );
    }
    double span(int n) =>
        n + (n - 1) * SigGeometry.gap + 2 * SigGeometry.trayPad;
    final usable = width - 2 * SigGeometry.margin;
    final besides =
        sides.contains(Direction.east) || sides.contains(Direction.west);
    double deviceAt(double t) {
      var d = deviceFor(t);
      if (besides) {
        final room = (usable - span(cols) * t) / 2;
        d = math.min(d, room / reachFactor);
      }
      // Never below the readable minimum (Phase 18F: devices are
      // destinations), but never wider than the tile pitch (neighbours
      // never overlap) nor taller than an edge row can seat.
      final pitch = t * (1 + SigGeometry.gap);
      return math.min(
        math.max(d, SigGeometry.deviceMin),
        math.min(
          SigGeometry.deviceMax,
          math.min(pitch * 0.98, t * (1 + 2 * SigGeometry.trayPad)),
        ),
      );
    }

    double reach(Direction s, double d) =>
        sides.contains(s) ? d * reachFactor : 0;
    double across(double t, double d) =>
        span(cols) * t + reach(Direction.west, d) + reach(Direction.east, d);
    double down(double t, double d) =>
        span(rows) * t + reach(Direction.north, d) + reach(Direction.south, d);
    bool fits(double t) {
      final d = deviceAt(t);
      return across(t, d) <= usable + 1e-6 && down(t, d) <= height + 1e-6;
    }

    var t = width * SigGeometry.boardWidth / span(cols);
    for (var i = 0; i < 800 && !fits(t); i++) {
      t *= 0.995;
    }
    final d = deviceAt(t);
    final left = (width - across(t, d)) / 2 + reach(Direction.west, d);
    final top =
        (height - down(t, d)) * align.clamp(0, 1) + reach(Direction.north, d);
    final frame = Rect.fromLTWH(left, top, span(cols) * t, span(rows) * t);
    return SigLayout._(
      rows: rows,
      cols: cols,
      tile: t,
      device: d,
      frame: frame,
      width: width,
      assembly: Rect.fromLTRB(
        frame.left - reach(Direction.west, d),
        frame.top - reach(Direction.north, d),
        frame.right + reach(Direction.east, d),
        frame.bottom + reach(Direction.south, d),
      ),
    );
  }

  final int rows;
  final int cols;

  /// Tile width.
  final double tile;

  /// Device box size.
  final double device;
  final Rect frame;

  /// Frame plus every device's visual bounds.
  final Rect assembly;

  /// Width of the board area the layout was fitted to.
  final double width;

  /// Frame width as a share of the full board-area width.
  double get widthShare => width <= 0 ? 0 : frame.width / width;

  double get gap => tile * SigGeometry.gap;
  double get pad => tile * SigGeometry.trayPad;
  double get radius => tile * SigGeometry.tileRadius;
  double get frameRadius => radius + pad;

  /// How far a device extends beyond the frame, per device size.
  static const double reachFactor =
      SigGeometry.deviceSeat + SigGeometry.deviceHalf;

  /// Preferred device size for a tile (before any side-room limit): never
  /// wider than the pitch, so neighbouring devices never overlap.
  static double deviceFor(double t) {
    final pitch = t * (1 + SigGeometry.gap);
    return math.min(t * SigGeometry.device, pitch * 0.92);
  }

  /// Link length between the frame and a device's contact.
  double get link => device * SigGeometry.deviceSeat;

  Rect tileRect(GridPosition p) => Rect.fromLTWH(
    frame.left + pad + p.col * (tile + gap),
    frame.top + pad + p.row * (tile + gap),
    tile,
    tile,
  );

  /// Midpoint of [a]'s tile edge.
  Offset tileEdge(TerminalAnchor a) {
    final r = tileRect(a.cell);
    return switch (a.side) {
      Direction.north => r.topCenter,
      Direction.east => r.centerRight,
      Direction.south => r.bottomCenter,
      Direction.west => r.centerLeft,
    };
  }

  /// Centre of the device at [a], just beyond the frame edge.
  Offset deviceCenter(TerminalAnchor a) {
    final r = tileRect(a.cell);
    final out = device * SigGeometry.deviceSeat;
    return switch (a.side) {
      Direction.north => Offset(r.center.dx, frame.top - out),
      Direction.east => Offset(frame.right + out, r.center.dy),
      Direction.south => Offset(r.center.dx, frame.bottom + out),
      Direction.west => Offset(frame.left - out, r.center.dy),
    };
  }

  /// Visual bounds of the device at [a] (glow and badge included).
  Rect deviceRect(TerminalAnchor a) => Rect.fromCenter(
    center: deviceCenter(a),
    width: device * 2 * SigGeometry.deviceHalf,
    height: device * 2 * SigGeometry.deviceHalf,
  );

  GridPosition? hitTest(Offset point) {
    if (!frame.contains(point)) return null;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final p = GridPosition(r, c);
        if (tileRect(p).inflate(gap / 2).contains(point)) return p;
      }
    }
    return null;
  }
}
