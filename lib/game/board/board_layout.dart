import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Geometry of the board assembly inside the game area (DESIGN_SYSTEM §5).
///
/// The *assembly* is the frame plus the sources and devices that sit on its
/// edge. The assembly is centred horizontally and anchored to the top of the
/// area, so the board sits right under the HUD (V5). Its full visual bounds
/// (device art, glow and channel plates included) always stay inside the
/// area: nothing is clipped on any level or viewport.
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
    double reach(Direction d, double t) =>
        terminalSides.contains(d) ? _reach(terminalSizeFor(t)) : 0;
    double assemblyW(double t) =>
        _span(cols) * t + reach(Direction.west, t) + reach(Direction.east, t);
    double assemblyH(double t) =>
        _span(rows) * t + reach(Direction.north, t) + reach(Direction.south, t);
    // Largest tile whose frame meets the board width target and whose whole
    // assembly fits the area.
    var tile = width * LayoutTokens.boardWidthFraction / _span(cols);
    for (var i = 0; i < 400; i++) {
      if (assemblyW(tile) <= width * LayoutTokens.boardAssemblyFraction &&
          assemblyH(tile) <= height) {
        break;
      }
      tile *= 0.99;
    }
    final left = reach(Direction.west, tile);
    return BoardLayout._(
      rows: rows,
      cols: cols,
      tileSize: tile,
      frame: Rect.fromLTWH(
        (width - assemblyW(tile)) / 2 + left,
        reach(Direction.north, tile),
        _span(cols) * tile,
        _span(rows) * tile,
      ),
      terminalSize: terminalSizeFor(tile),
    );
  }

  /// Frame padding around the tiles, as a fraction of the tile.
  static const double padFraction = 0.08;

  /// Distance from the frame edge to a terminal's centre, per terminal
  /// size: devices sit on the frame rim (V5).
  static const double centreOffset = 0.30;

  /// Visual half-extent of a terminal (art, glow, channel plate), per
  /// terminal size. Painters stay inside it.
  static const double visualHalf = 0.60;

  /// Smallest and largest terminal (logical pixels).
  static const double minTerminal = 34;
  static const double maxTerminal = 84;

  /// Terminal size per tile.
  static const double terminalFraction = 0.76;

  final int rows;
  final int cols;
  final double tileSize;

  /// The raised board frame (tiles plus padding).
  final Rect frame;
  final double terminalSize;

  double get gap => tileSize * LayoutTokens.tileGapFraction;
  double get padding => tileSize * padFraction;

  /// Terminal size for a tile of [tile] logical pixels. Neighbouring
  /// terminals on one side never overlap: the size stays under the pitch.
  static double terminalSizeFor(double tile) {
    final pitch = tile * (1 + LayoutTokens.tileGapFraction) * 0.92;
    return (tile * terminalFraction).clamp(
      math.min(minTerminal, pitch),
      math.min(maxTerminal, math.max(minTerminal, pitch)),
    );
  }

  /// Frame size in tiles for [n] cells (tiles, gaps, padding).
  static double _span(int n) =>
      n + (n - 1) * LayoutTokens.tileGapFraction + 2 * padFraction;

  /// How far a terminal's visual bounds reach beyond the frame edge.
  static double _reach(double terminal) =>
      terminal * (centreOffset + visualHalf);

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
    final out = padding + terminalSize * centreOffset;
    return switch (anchor.side) {
      Direction.north => Offset(tile.center.dx, tile.top - out),
      Direction.south => Offset(tile.center.dx, tile.bottom + out),
      Direction.west => Offset(tile.left - out, tile.center.dy),
      Direction.east => Offset(tile.right + out, tile.center.dy),
    };
  }

  /// Everything a terminal can paint (art, glow, channel plate).
  Rect terminalVisualRect(TerminalAnchor anchor) => Rect.fromCircle(
    center: terminalCenter(anchor),
    radius: terminalSize * visualHalf,
  );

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

  /// The visual bounds of the whole assembly for [anchors].
  Rect assemblyBounds(Iterable<TerminalAnchor> anchors) {
    var r = frame;
    for (final a in anchors) {
      r = r.expandToInclude(terminalVisualRect(a));
    }
    return r;
  }

  /// Width of a conductor track on a tile of this layout.
  double get conduitWidth => tileSize * conduitFraction;

  /// Conductor track width as a fraction of the tile (DESIGN_SYSTEM §5).
  static const double conduitFraction = 0.13;

  /// Corner radius of a tile.
  double get tileRadius => Radii.forTile(tileSize);

  /// Corner radius of the frame.
  double get frameRadius => math.max(Radii.board, tileRadius + padding * 0.6);
}
