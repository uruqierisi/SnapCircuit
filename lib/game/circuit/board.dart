import 'package:snap_circuit/game/circuit/direction.dart';
import 'package:snap_circuit/game/circuit/grid_position.dart';
import 'package:snap_circuit/game/circuit/tile.dart';

/// An immutable rectangular grid of [Tile]s stored in row-major order.
///
/// A tile's stable identifier is its row-major index ([idOf]). Board topology
/// never changes during play, so the identifier never changes either.
final class Board {
  /// Creates a board. Throws an [ArgumentError] if the dimensions are not
  /// positive or [tiles] does not contain exactly `rows * cols` tiles.
  Board({required this.rows, required this.cols, required List<Tile> tiles})
    : _tiles = List.unmodifiable(tiles) {
    if (rows < 1 || cols < 1) {
      throw ArgumentError('Board must be at least 1x1, got ${rows}x$cols');
    }
    if (tiles.length != rows * cols) {
      throw ArgumentError.value(
        tiles.length,
        'tiles',
        'Expected ${rows * cols} tiles for a ${rows}x$cols board',
      );
    }
  }

  /// Creates a board from a list of rows. Throws an [ArgumentError] if the
  /// rows are empty or ragged.
  factory Board.fromRows(List<List<Tile>> rows) {
    if (rows.isEmpty || rows.first.isEmpty) {
      throw ArgumentError('Board must be at least 1x1');
    }
    final cols = rows.first.length;
    if (rows.any((row) => row.length != cols)) {
      throw ArgumentError('All board rows must have $cols tiles');
    }
    return Board(
      rows: rows.length,
      cols: cols,
      tiles: [for (final row in rows) ...row],
    );
  }

  final int rows;
  final int cols;
  final List<Tile> _tiles;

  /// All tiles in row-major order (unmodifiable).
  List<Tile> get tiles => _tiles;

  /// Number of cells.
  int get cellCount => _tiles.length;

  bool contains(GridPosition position) =>
      position.row >= 0 &&
      position.row < rows &&
      position.col >= 0 &&
      position.col < cols;

  /// Whether [position] is inside the board and its neighbour toward [side]
  /// lies outside, i.e. a terminal can be attached there.
  bool isBoundary(GridPosition position, Direction side) =>
      contains(position) && !contains(position.step(side));

  /// Stable tile identifier (row-major index) of [position].
  int idOf(GridPosition position) {
    _checkContains(position);
    return position.row * cols + position.col;
  }

  /// Position of the tile with identifier [id].
  GridPosition positionOf(int id) {
    RangeError.checkValidIndex(id, _tiles, 'id');
    return GridPosition(id ~/ cols, id % cols);
  }

  Tile tileAt(GridPosition position) => _tiles[idOf(position)];

  /// All positions in row-major order.
  Iterable<GridPosition> get positions sync* {
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        yield GridPosition(r, c);
      }
    }
  }

  /// A copy of this board with [tile] at [position].
  Board withTile(GridPosition position, Tile tile) {
    final next = List<Tile>.of(_tiles);
    next[idOf(position)] = tile;
    return Board(rows: rows, cols: cols, tiles: next);
  }

  /// Rotates the tile at [position] 90° clockwise if the rules allow it.
  ///
  /// Locked tiles and tiles whose ports would not change are reported, not
  /// rotated, so callers can avoid charging a move (GDD §9.4–9.5).
  RotationOutcome rotate(GridPosition position) {
    final tile = tileAt(position);
    if (tile.locked) return RotationBlockedLocked(position);
    if (!tile.rotatesMeaningfully) return RotationWithoutEffect(position);
    return Rotated(position, withTile(position, tile.rotatedClockwise()));
  }

  /// Whether the tiles at [position] and its neighbour toward [direction]
  /// expose reciprocal ports to each other.
  bool connects(GridPosition position, Direction direction) {
    final neighbour = position.step(direction);
    if (!contains(position) || !contains(neighbour)) return false;
    return tileAt(position).ports.has(direction) &&
        tileAt(neighbour).ports.has(direction.opposite);
  }

  void _checkContains(GridPosition position) {
    if (!contains(position)) {
      throw RangeError('$position is outside the ${rows}x$cols board');
    }
  }

  @override
  bool operator ==(Object other) {
    if (other is! Board || other.rows != rows || other.cols != cols) {
      return false;
    }
    for (var i = 0; i < _tiles.length; i++) {
      if (_tiles[i] != other._tiles[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(rows, cols, Object.hashAll(_tiles));

  @override
  String toString() => [
    for (var r = 0; r < rows; r++)
      _tiles.sublist(r * cols, (r + 1) * cols).map((t) => t.token).join(' '),
  ].join('\n');
}

/// The result of asking a [Board] to rotate one tile.
sealed class RotationOutcome {
  const RotationOutcome(this.position);

  final GridPosition position;
}

/// The tile rotated; [board] is the new board.
final class Rotated extends RotationOutcome {
  const Rotated(super.position, this.board);

  final Board board;
}

/// The tile is locked and did not rotate.
final class RotationBlockedLocked extends RotationOutcome {
  const RotationBlockedLocked(super.position);
}

/// The tile cannot change its ports (cross or empty), so nothing happened.
final class RotationWithoutEffect extends RotationOutcome {
  const RotationWithoutEffect(super.position);
}
