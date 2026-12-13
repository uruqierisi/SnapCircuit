import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/generation/generator_params.dart';
import 'package:snap_circuit/game/generation/seeded_random.dart';
import 'package:snap_circuit/game/solver/solver.dart';

/// A generated puzzle with its verified solution.
final class GeneratedPuzzle {
  const GeneratedPuzzle({
    required this.seed,
    required this.puzzle,
    required this.solution,
    required this.cost,
    required this.costIsProvenMinimum,
    required this.solverStatus,
    required this.solverNodes,
  });

  final int seed;

  /// The scrambled starting puzzle.
  final CircuitPuzzle puzzle;

  /// A verified solving board (the solver's, or the generator's witness when
  /// the solver hit its limit).
  final Board solution;

  /// Taps from the start to [solution].
  final int cost;
  final bool costIsProvenMinimum;

  /// The solver's verdict on the start board.
  final SolveStatus solverStatus;
  final int solverNodes;
}

/// Seeded procedural puzzle generator (GDD §16.1, TDD §3).
///
/// Builds a solved circuit first (paths from receivers to their channel's
/// source), fills the rest with decoys, locks and scrambles tiles, then asks
/// [CircuitSolver] for the real cost from the scrambled start. The same
/// parameters, seed and [version] always give the same puzzle.
abstract final class LevelGenerator {
  /// Bumped whenever output for the same parameters and seed changes.
  static const int version = 1;

  static const int _decoyRerolls = 24;
  static const int _scrambleRetries = 24;

  /// Generates a puzzle, or returns null if this seed does not produce an
  /// acceptable one (callers try the next seed).
  ///
  /// Throws an [ArgumentError] if [params] are invalid.
  static GeneratedPuzzle? generate(
    GeneratorParams params,
    int seed, {
    SolverLimits limits = const SolverLimits(),
  }) {
    final problems = params.problems;
    if (problems.isNotEmpty) {
      throw ArgumentError('Invalid generator params: ${problems.join('; ')}');
    }
    final random = SeededRandom(seed);
    final layout = _Layout.place(params, random);
    if (layout == null || !layout.route(params, random)) return null;

    final solved = _solvedPuzzle(params, layout, random);
    if (solved == null) return null;
    final start = _scramble(solved, random);
    if (start == null) return null;
    // The witness cost bounds the optimum from above: below the window,
    // the seed can never qualify, so skip the (expensive) search. Output
    // is unchanged; only wasted solver runs are avoided.
    if (rotationCost(start.board, solved.board) < params.minCost) return null;

    final result = CircuitSolver.solve(start, limits: limits);
    final Board solution;
    final int cost;
    switch (result.status) {
      case SolveStatus.optimal || SolveStatus.feasible:
        solution = result.solution!;
        cost = result.cost!;
      case SolveStatus.unknown:
        solution = solved.board;
        cost = rotationCost(start.board, solution);
      case SolveStatus.unsolvable:
        throw StateError('Generated puzzle with a known witness is unsolvable');
    }
    if (cost < params.minCost || cost > params.maxCost) return null;
    return GeneratedPuzzle(
      seed: seed,
      puzzle: start,
      solution: solution,
      cost: cost,
      costIsProvenMinimum: result.costIsProvenMinimum,
      solverStatus: result.status,
      solverNodes: result.nodesExplored,
    );
  }

  static CircuitPuzzle? _solvedPuzzle(
    GeneratorParams params,
    _Layout layout,
    SeededRandom random,
  ) {
    final cellCount = params.rows * params.cols;
    final free = [
      for (var cell = 0; cell < cellCount; cell++)
        if (layout.masks[cell] == 0) cell,
    ];
    if (free.length < params.emptyCells) return null;
    final empty = random.shuffled(free).take(params.emptyCells).toSet();
    final decoyTypes = [
      TileType.straight,
      TileType.straight,
      TileType.corner,
      TileType.corner,
      TileType.corner,
      if (params.allowTee) TileType.tee,
      if (params.allowTee) TileType.tee,
      if (params.allowCross) TileType.cross,
    ];
    final decoyTileTypes = {
      for (final cell in free)
        if (!empty.contains(cell)) cell: random.pick(decoyTypes),
    };

    for (var attempt = 0; attempt < _decoyRerolls; attempt++) {
      final tiles = List.generate(cellCount, (cell) {
        final mask = layout.masks[cell];
        if (mask != 0) return _tileFor(PortMask(mask));
        final type = decoyTileTypes[cell];
        if (type == null) return Tile.empty();
        return Tile(type, orientation: random.nextInt(4));
      });
      final board = _lock(
        Board(rows: params.rows, cols: params.cols, tiles: tiles),
        params.lockedTiles,
        layout,
        random,
      );
      if (board == null) return null;
      final puzzle = CircuitPuzzle(
        board: board,
        sources: layout.sources,
        receivers: layout.receivers,
      );
      if (CircuitAnalyzer.analyze(puzzle).isSolved) return puzzle;
    }
    return null;
  }

  static Tile _tileFor(PortMask mask) {
    for (final type in TileType.values) {
      if (type.basePorts.count != mask.count) continue;
      for (var orientation = 0; orientation < type.period; orientation++) {
        if (type.basePorts.rotatedClockwise(orientation) == mask) {
          return Tile(type, orientation: orientation);
        }
      }
    }
    throw StateError('No tile exposes mask ${mask.bits}');
  }

  /// Locks [count] rotatable tiles, alternating circuit and decoy tiles.
  static Board? _lock(
    Board board,
    int count,
    _Layout layout,
    SeededRandom random,
  ) {
    if (count == 0) return board;
    bool rotatable(int cell) => board.tiles[cell].rotatesMeaningfully;
    final onPath = random.shuffled([
      for (var c = 0; c < board.cellCount; c++)
        if (layout.masks[c] != 0 && rotatable(c)) c,
    ]);
    final decoys = random.shuffled([
      for (var c = 0; c < board.cellCount; c++)
        if (layout.masks[c] == 0 && rotatable(c)) c,
    ]);
    final chosen = <int>[];
    for (var i = 0; chosen.length < count; i++) {
      if (i >= onPath.length && i >= decoys.length) return null;
      if (i < onPath.length) chosen.add(onPath[i]);
      if (chosen.length < count && i < decoys.length) chosen.add(decoys[i]);
    }
    var locked = board;
    for (final cell in chosen) {
      final position = board.positionOf(cell);
      locked = locked.withTile(
        position,
        board.tiles[cell].copyWith(locked: true),
      );
    }
    return locked;
  }

  /// Randomises every rotatable tile; rejects starts that are already solved.
  static CircuitPuzzle? _scramble(CircuitPuzzle solved, SeededRandom random) {
    for (var attempt = 0; attempt < _scrambleRetries; attempt++) {
      final tiles = [
        for (final tile in solved.board.tiles)
          tile.rotatesMeaningfully
              ? tile.copyWith(orientation: random.nextInt(4))
              : tile,
      ];
      final start = solved.withBoard(
        Board(rows: solved.board.rows, cols: solved.board.cols, tiles: tiles),
      );
      if (!CircuitAnalyzer.analyze(start).isSolved) return start;
    }
    return null;
  }
}

/// Terminal placement and routed solution masks for one candidate.
final class _Layout {
  _Layout._(this.rows, this.cols, this.sources, this.receivers)
    : masks = List.filled(rows * cols, 0),
      owner = List.filled(rows * cols, -1);

  final int rows;
  final int cols;
  final List<PowerSource> sources;
  final List<Receiver> receivers;
  final List<int> masks;
  final List<int> owner; // channel routed through a cell, or -1

  static const _kinds = DeviceKind.values;

  /// Places one source per channel and the receivers on distinct boundary
  /// cells. Returns null if they do not fit.
  static _Layout? place(GeneratorParams params, SeededRandom random) {
    final board = Board(
      rows: params.rows,
      cols: params.cols,
      tiles: List.filled(params.rows * params.cols, Tile.empty()),
    );
    final anchors = random.shuffled([
      for (final position in board.positions)
        for (final side in Direction.values)
          if (board.isBoundary(position, side)) TerminalAnchor(position, side),
    ]);
    final usedCells = <GridPosition>{};
    final picked = <TerminalAnchor>[];
    for (final anchor in anchors) {
      if (picked.length == params.channels + params.receivers) break;
      if (usedCells.add(anchor.cell)) picked.add(anchor);
    }
    if (picked.length < params.channels + params.receivers) return null;
    final sources = [
      for (var c = 0; c < params.channels; c++)
        PowerSource(id: 's${c + 1}', anchor: picked[c], channel: ChannelId(c)),
    ];
    final receivers = [
      for (var i = 0; i < params.receivers; i++)
        Receiver(
          id: 'r${i + 1}',
          kind: _kinds[random.nextInt(_kinds.length)],
          anchor: picked[params.channels + i],
          channel: ChannelId(i % params.channels),
        ),
    ];
    return _Layout._(params.rows, params.cols, sources, receivers);
  }

  int _index(GridPosition p) => p.row * cols + p.col;

  /// Routes every receiver to its channel's tree. Returns false on failure.
  bool route(GeneratorParams params, SeededRandom random) {
    final reserved = <int, int>{};
    for (final s in sources) {
      reserved[_index(s.anchor.cell)] = s.channel.value;
    }
    for (final r in receivers) {
      reserved[_index(r.anchor.cell)] = r.channel.value;
    }
    for (final s in sources) {
      final cell = _index(s.anchor.cell);
      owner[cell] = s.channel.value;
      masks[cell] |= s.anchor.side.bit;
    }
    final maxPorts = params.allowCross ? 4 : (params.allowTee ? 3 : 2);
    for (final receiver in random.shuffled(receivers)) {
      final channel = receiver.channel.value;
      final start = _index(receiver.anchor.cell);
      masks[start] |= receiver.anchor.side.bit;
      if (PortMask(masks[start]).count > maxPorts) return false;
      // An earlier path of the same channel may already run through here.
      if (owner[start] == channel) continue;
      final path = _shortestRandomPath(
        start,
        channel,
        reserved,
        maxPorts,
        random,
      );
      if (path == null) return false;
      for (var i = 0; i < path.length; i++) {
        owner[path[i]] = channel;
        if (i + 1 < path.length) _link(path[i], path[i + 1]);
      }
      if (masks.any((m) => PortMask(m).count > maxPorts)) return false;
    }
    return true;
  }

  void _link(int a, int b) {
    for (final d in Direction.values) {
      final row = a ~/ cols + d.rowDelta;
      final col = a % cols + d.colDelta;
      if (row * cols + col == b &&
          row >= 0 &&
          row < rows &&
          col >= 0 &&
          col < cols) {
        masks[a] |= d.bit;
        masks[b] |= d.opposite.bit;
        return;
      }
    }
    throw StateError('Cells $a and $b are not adjacent');
  }

  /// Randomly weighted shortest path from [start] to the existing tree of
  /// [channel], through free cells. Joins only tree cells with a spare port.
  List<int>? _shortestRandomPath(
    int start,
    int channel,
    Map<int, int> reserved,
    int maxPorts,
    SeededRandom random,
  ) {
    final cellCount = rows * cols;
    final weight = List.generate(cellCount, (_) => 1 + random.nextInt(4));
    final dist = List.filled(cellCount, 1 << 30);
    final previous = List.filled(cellCount, -1);
    final done = List.filled(cellCount, false);
    dist[start] = 0;
    bool isTarget(int cell) =>
        cell != start &&
        owner[cell] == channel &&
        PortMask(masks[cell]).count < maxPorts;
    bool passable(int cell) =>
        owner[cell] == -1 &&
        (reserved[cell] == null || reserved[cell] == channel) &&
        masks[cell] == 0;

    for (var step = 0; step < cellCount; step++) {
      var cell = -1;
      for (var c = 0; c < cellCount; c++) {
        if (!done[c] &&
            dist[c] < (1 << 30) &&
            (cell < 0 || dist[c] < dist[cell])) {
          cell = c;
        }
      }
      if (cell < 0) return null;
      done[cell] = true;
      if (isTarget(cell)) {
        final path = <int>[];
        for (var c = cell; c >= 0; c = previous[c]) {
          path.add(c);
        }
        return path.reversed.toList();
      }
      if (cell != start && !passable(cell)) continue;
      for (final d in Direction.values) {
        final row = cell ~/ cols + d.rowDelta;
        final col = cell % cols + d.colDelta;
        if (row < 0 || row >= rows || col < 0 || col >= cols) continue;
        final next = row * cols + col;
        if (done[next] || !(passable(next) || isTarget(next))) continue;
        final candidate = dist[cell] + weight[next];
        if (candidate < dist[next]) {
          dist[next] = candidate;
          previous[next] = cell;
        }
      }
    }
    return null;
  }
}
