import 'package:snap_circuit/game/circuit/circuit.dart';

/// Symmetry-independent fingerprint of a puzzle's circuit, used to reject
/// duplicate levels (GDD §9: levels must not repeat).
///
/// It covers the port masks of cells powered in [solution], the positions
/// of empty cells and the terminals. Unpowered decoy tiles are ignored:
/// they are random filler, so two levels that differ only in decoys count
/// as the same level. Canonicalised over the 8 rotations and reflections
/// of a square board, or the 4 of a rectangle, so turned or mirrored copies
/// collide.
String puzzleSignature(CircuitPuzzle puzzle, Board solution) {
  final analysis = CircuitAnalyzer.analyze(puzzle.withBoard(solution));
  final square = solution.rows == solution.cols;
  String? best;
  for (final transform in square ? _all : _rectangular) {
    final key = _encode(puzzle, solution, analysis, transform);
    if (best == null || key.compareTo(best) < 0) best = key;
  }
  return best ?? '';
}

/// (mirror left-right first, then clockwise quarter turns).
typedef _Transform = (bool, int);

const List<_Transform> _all = [
  (false, 0),
  (false, 1),
  (false, 2),
  (false, 3),
  (true, 0),
  (true, 1),
  (true, 2),
  (true, 3),
];

/// Transforms that keep a rectangle's dimensions.
const List<_Transform> _rectangular = [
  (false, 0),
  (false, 2),
  (true, 0),
  (true, 2),
];

String _encode(
  CircuitPuzzle puzzle,
  Board solution,
  CircuitAnalysis analysis,
  _Transform transform,
) {
  final (rows, cols) = transform.$2.isOdd
      ? (solution.cols, solution.rows)
      : (solution.rows, solution.cols);
  final cells = List.filled(rows * cols, '.');
  for (final position in solution.positions) {
    final tile = solution.tileAt(position);
    final String code;
    if (tile.type == TileType.empty) {
      code = 'e';
    } else if (analysis.isPowered(position)) {
      code = _mapMask(tile.ports, transform).toRadixString(16);
    } else {
      continue;
    }
    final (cell, _) = _map(position, Direction.north, solution, transform);
    cells[cell.row * cols + cell.col] = code;
  }
  final terminals = [
    for (final s in puzzle.sources)
      _terminal('s${s.channel.value}', s.anchor, solution, transform),
    for (final r in puzzle.receivers)
      _terminal(
        'r${r.channel.value}${r.required ? '' : '?'}',
        r.anchor,
        solution,
        transform,
      ),
  ]..sort();
  return '${rows}x$cols|${cells.join()}|${terminals.join(',')}';
}

String _terminal(
  String tag,
  TerminalAnchor anchor,
  Board board,
  _Transform transform,
) {
  final (cell, side) = _map(anchor.cell, anchor.side, board, transform);
  return '$tag@${cell.row}.${cell.col}${side.code}';
}

(GridPosition, Direction) _map(
  GridPosition p,
  Direction side,
  Board board,
  _Transform transform,
) {
  var rows = board.rows;
  var cols = board.cols;
  var row = p.row;
  var col = p.col;
  var d = side;
  if (transform.$1) {
    col = cols - 1 - col;
    if (d == Direction.east || d == Direction.west) d = d.opposite;
  }
  for (var i = 0; i < transform.$2; i++) {
    final nextRow = col;
    col = rows - 1 - row;
    row = nextRow;
    final swap = rows;
    rows = cols;
    cols = swap;
    d = d.rotatedClockwise();
  }
  return (GridPosition(row, col), d);
}

int _mapMask(PortMask mask, _Transform transform) {
  var bits = 0;
  for (var d in mask.directions) {
    if (transform.$1 && (d == Direction.east || d == Direction.west)) {
      d = d.opposite;
    }
    bits |= d.rotatedClockwise(transform.$2).bit;
  }
  return bits;
}

/// Like [puzzleSignature], and also blind to channel numbering: two
/// puzzles whose channels are merely relabelled (channel 0 swapped with
/// channel 1) share one fingerprint. Used by campaign v2 (Phase 16) to
/// reject duplicates and near-duplicates across all 10,000 levels.
/// [puzzleSignature] stays unchanged so campaign v1 rebuilds identically.
String topologyFingerprint(CircuitPuzzle puzzle, Board solution) {
  final analysis = CircuitAnalyzer.analyze(puzzle.withBoard(solution));
  final square = solution.rows == solution.cols;
  String? best;
  for (final transform in square ? _all : _rectangular) {
    final key = _relabel(_encode(puzzle, solution, analysis, transform));
    if (best == null || key.compareTo(best) < 0) best = key;
  }
  return best ?? '';
}

/// Renumbers channels in [signature] by first appearance in its sorted
/// terminal list (terminals sort by position once the channel digit is
/// masked), so channel labels carry no identity.
String _relabel(String signature) {
  final parts = signature.split('|');
  if (parts.length != 3 || parts[2].isEmpty) return signature;
  final terminals =
      parts[2].split(',').map((t) {
        final at = t.indexOf('@');
        // tag = s<ch> or r<ch>[?]; position after '@'.
        return (
          kind: t[0],
          channel: t.substring(1, at).replaceAll('?', ''),
          optional: t.substring(1, at).endsWith('?'),
          where: t.substring(at + 1),
        );
      }).toList()..sort((a, b) {
        final byWhere = a.where.compareTo(b.where);
        return byWhere != 0 ? byWhere : a.kind.compareTo(b.kind);
      });
  final labels = <String, int>{};
  final out = [
    for (final t in terminals)
      '${t.kind}${labels.putIfAbsent(t.channel, () => labels.length)}'
          '${t.optional ? '?' : ''}@${t.where}',
  ]..sort();
  return '${parts[0]}|${parts[1]}|${out.join(',')}';
}
