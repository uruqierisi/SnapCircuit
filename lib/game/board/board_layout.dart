import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Geometry of the board inside the game area (DESIGN_SYSTEM §5, TDD §5).
///
/// The frame targets [LayoutTokens.boardWidthFraction] of the width. Tiles
/// are square. Sources and devices sit outside the frame, so the board
/// shrinks only as far as needed to keep them on screen.
final class BoardLayout {
  BoardLayout._({
    required this.rows,
    required this.cols,
    required this.tileSize,
    required this.frame,
    required this.terminalSize,
  });

  /// Lays out a [rows]×[cols] board in a [width]×[height] area, leaving room
  /// for terminals on [terminalSides].
  factory BoardLayout.fit({
    required double width,
    required double height,
    required int rows,
    required int cols,
    Set<Direction> terminalSides = const {},
  }) {
    if (rows < 1 || cols < 1) throw ArgumentError('empty board');
    if (width <= 0 || height <= 0) {
      return BoardLayout._(
        rows: rows,
        cols: cols,
        tileSize: 0,
        frame: Rect.zero,
        terminalSize: 0,
      );
    }
    final horizontal = [
      Direction.west,
      Direction.east,
    ].where(terminalSides.contains).length;
    final vertical = [
      Direction.north,
      Direction.south,
    ].where(terminalSides.contains).length;
    // Largest tile that keeps the frame within 90 % of the width and the
    // frame plus terminals inside the area.
    var tile = width * LayoutTokens.boardWidthFraction / _span(cols);
    for (var i = 0; i < 200; i++) {
      final t = terminalSizeFor(tile);
      final w = _span(cols) * tile + horizontal * _sideReach(t);
      final h = _span(rows) * tile + vertical * _endReach(t);
      if (w <= width * _edgeFraction && h <= height) break;
      tile *= 0.98;
    }
    final t = terminalSizeFor(tile);
    final frameW = _span(cols) * tile;
    final frameH = _span(rows) * tile;
    final top = terminalSides.contains(Direction.north) ? _endReach(t) : 0.0;
    final bottom = terminalSides.contains(Direction.south) ? _endReach(t) : 0.0;
    final used = frameH + top + bottom;
    final y = (height - used) / 2 + top;
    final x = (width - frameW) / 2;
    return BoardLayout._(
      rows: rows,
      cols: cols,
      tileSize: tile,
      frame: Rect.fromLTWH(x, y, frameW, frameH),
      terminalSize: t,
    );
  }

  /// Devices may reach into the outer 1 % of the screen edge.
  static const double _edgeFraction = 0.98;

  /// Frame padding around the tiles, as a fraction of the tile.
  static const double padFraction = 0.08;

  /// Connector stub between a terminal and the frame, per terminal size.
  static const double stubFraction = 0.22;

  /// Side terminals sit closer: centre offset from the tile edge, per
  /// terminal size (beyond the frame padding).
  static const double sideOffset = 0.42;

  /// Smallest and largest terminal (logical pixels).
  static const double minTerminal = 32;
  static const double maxTerminal = 48;

  final int rows;
  final int cols;
  final double tileSize;

  /// The raised board frame (tiles plus padding).
  final Rect frame;
  final double terminalSize;

  double get gap => tileSize * LayoutTokens.tileGapFraction;
  double get padding => tileSize * padFraction;

  /// Terminal size for a tile of [tile] logical pixels.
  static double terminalSizeFor(double tile) =>
      (tile * 0.56).clamp(minTerminal, maxTerminal);

  /// Frame size in tiles for [n] cells (tiles, gaps, padding).
  static double _span(int n) =>
      n + (n - 1) * LayoutTokens.tileGapFraction + 2 * padFraction;

  /// How far a side terminal reaches beyond the frame (it may overlap the
  /// frame padding slightly, as in V5).
  static double _sideReach(double t) => t * (0.5 + sideOffset);

  /// How far a top or bottom terminal reaches beyond the frame.
  static double _endReach(double t) => t * (1 + stubFraction);

  /// Rectangle of the tile at [position].
  Rect tileRect(GridPosition position) => Rect.fromLTWH(
    frame.left + padding + position.col * (tileSize + gap),
    frame.top + padding + position.row * (tileSize + gap),
    tileSize,
    tileSize,
  );

  /// The tile under [point], or null between tiles and outside the board.
  GridPosition? hitTest(Offset point) {
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final p = GridPosition(r, c);
        if (tileRect(p).inflate(gap / 2).contains(point)) return p;
      }
    }
    return null;
  }

  /// Centre of the terminal attached to [anchor].
  Offset terminalCenter(TerminalAnchor anchor) {
    final tile = tileRect(anchor.cell);
    final reach = switch (anchor.side) {
      Direction.north ||
      Direction.south => padding + terminalSize * (0.5 + stubFraction),
      Direction.east || Direction.west => padding + terminalSize * sideOffset,
    };
    return switch (anchor.side) {
      Direction.north => Offset(tile.center.dx, tile.top - reach),
      Direction.south => Offset(tile.center.dx, tile.bottom + reach),
      Direction.west => Offset(tile.left - reach, tile.center.dy),
      Direction.east => Offset(tile.right + reach, tile.center.dy),
    };
  }

  /// Point on the tile edge where [anchor]'s connector meets the tile.
  Offset tileEdgePoint(TerminalAnchor anchor) {
    final tile = tileRect(anchor.cell);
    return switch (anchor.side) {
      Direction.north => tile.topCenter,
      Direction.south => tile.bottomCenter,
      Direction.west => tile.centerLeft,
      Direction.east => tile.centerRight,
    };
  }

  /// Width of a conduit band on a tile of this layout.
  double get conduitWidth => tileSize * conduitFraction;

  /// Conduit band width as a fraction of the tile (DESIGN_SYSTEM §5).
  static const double conduitFraction = 0.22;

  /// Corner radius of a tile.
  double get tileRadius => Radii.forTile(tileSize);

  /// Corner radius of the frame.
  double get frameRadius => math.max(Radii.board, tileRadius + padding * 0.6);
}
