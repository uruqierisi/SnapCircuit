import 'package:snap_circuit/game/circuit/circuit.dart';

/// Internal to the solver: one orientation a tile can be tapped into.
final class SearchOption {
  const SearchOption(this.orientation, this.mask, this.cost);

  final int orientation;
  final int mask;

  /// Clockwise taps from the current orientation.
  final int cost;
}

/// Internal to the solver: a source or required receiver as cell, side
/// index (north 0 … west 3) and channel bit.
final class SearchTerminal {
  const SearchTerminal(this.cell, this.side, this.bit);

  final int cell;
  final int side;
  final int bit;
}

/// Precomputed, immutable search data for one puzzle (TDD §3).
///
/// Built by [SearchModel.build], which returns null when some cell next to
/// a required receiver can never face it: the puzzle is then unsolvable.
final class SearchModel {
  SearchModel._({
    required this.puzzle,
    required this.options,
    required this.exposable,
    required this.pairExtra,
    required this.receivers,
    required this.sources,
    required this.sourcesAt,
  });

  static const int inf = 1 << 30;

  static SearchModel? build(CircuitPuzzle puzzle) {
    final board = puzzle.board;
    final channelBits = _channelBits(puzzle);
    SearchTerminal terminal(TerminalAnchor anchor, ChannelId channel) =>
        SearchTerminal(
          board.idOf(anchor.cell),
          anchor.side.index,
          channelBits[channel.value] ?? 0,
        );
    final sources = [
      for (final s in puzzle.sources) terminal(s.anchor, s.channel),
    ];
    final receivers = [
      for (final r in puzzle.receivers)
        if (r.required) terminal(r.anchor, r.channel),
    ];
    final mustExpose = List.filled(board.cellCount, 0);
    for (final r in receivers) {
      mustExpose[r.cell] |= 1 << r.side;
    }
    final options = List.generate(
      board.cellCount,
      (cell) => _optionsFor(board.tiles[cell], mustExpose[cell]),
    );
    if (options.any((o) => o.isEmpty)) return null;
    return SearchModel._(
      puzzle: puzzle,
      options: options,
      exposable: [
        for (final o in options)
          o.fold(0, (mask, option) => mask | option.mask),
      ],
      pairExtra: [for (final o in options) _pairExtras(o)],
      receivers: receivers,
      sources: sources,
      sourcesAt: List.generate(
        board.cellCount,
        (cell) => [
          for (final s in sources)
            if (s.cell == cell) s,
        ],
      ),
    );
  }

  final CircuitPuzzle puzzle;

  /// Options per cell, cheapest first.
  final List<List<SearchOption>> options;

  /// OR of option masks per cell: the sides a cell could ever expose.
  final List<int> exposable;

  /// `[cell][a * 4 + b]`: extra cost (over the cheapest option) of an
  /// option linking sides a and b, or [inf].
  final List<List<int>> pairExtra;
  final List<SearchTerminal> receivers;
  final List<SearchTerminal> sources;
  final List<List<SearchTerminal>> sourcesAt;

  Board get board => puzzle.board;
  int get cellCount => board.cellCount;

  /// Neighbour of [cell] in direction index [dir], or -1 off the board.
  int neighbour(int cell, int dir) {
    final d = Direction.values[dir];
    final row = cell ~/ board.cols + d.rowDelta;
    final col = cell % board.cols + d.colDelta;
    if (row < 0 || row >= board.rows || col < 0 || col >= board.cols) {
      return -1;
    }
    return row * board.cols + col;
  }

  /// Breadth-first from required receivers, then sources, so the search
  /// grows connected regions and sealing is detected early. Cells with a
  /// single option are fixed up front and left out.
  List<int> variableOrder() {
    final seen = List.filled(cellCount, false);
    final queue = <int>[];
    void visit(int cell) {
      if (!seen[cell]) {
        seen[cell] = true;
        queue.add(cell);
      }
    }

    for (final r in receivers) {
      visit(r.cell);
    }
    for (final s in sources) {
      visit(s.cell);
    }
    for (var head = 0; head < queue.length; head++) {
      for (var dir = 0; dir < 4; dir++) {
        final next = neighbour(queue[head], dir);
        if (next >= 0) visit(next);
      }
    }
    for (var cell = 0; cell < cellCount; cell++) {
      visit(cell);
    }
    return [
      for (final cell in queue)
        if (options[cell].length > 1) cell,
    ];
  }

  static List<SearchOption> _optionsFor(Tile tile, int mustExpose) => [
    for (var turns = 0; turns < tile.reachablePorts.length; turns++)
      if (tile.reachablePorts[turns].bits & mustExpose == mustExpose)
        SearchOption(
          (tile.orientation + turns) % 4,
          tile.reachablePorts[turns].bits,
          turns,
        ),
  ];

  static List<int> _pairExtras(List<SearchOption> options) {
    final min = options.first.cost;
    return List.generate(16, (ab) {
      final need = (1 << (ab ~/ 4)) | (1 << (ab % 4));
      var best = inf;
      for (final o in options) {
        if (o.mask & need == need && o.cost - min < best) best = o.cost - min;
      }
      return best;
    });
  }

  /// One bit per distinct channel, in ascending channel order.
  static Map<int, int> _channelBits(CircuitPuzzle puzzle) {
    final values = {
      for (final s in puzzle.sources) s.channel.value,
      for (final r in puzzle.receivers) r.channel.value,
    }.toList()..sort();
    if (values.length > 31) {
      throw ArgumentError('The solver supports at most 31 channels');
    }
    return {for (var i = 0; i < values.length; i++) values[i]: 1 << i};
  }
}
