import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/solver/search_model.dart';
import 'package:snap_circuit/game/solver/solve_result.dart';

/// Depth-first branch and bound over tile orientations (TDD §3).
///
/// Prunes on (1) channel conflicts, which are monotone as tiles are fixed,
/// (2) sealed components that hold a receiver without its channel, and
/// (3) an admissible lower bound: per receiver, the cheapest tap path to a
/// source of its channel. Every solution is re-verified with
/// [CircuitAnalyzer]. Internal to the solver; use `CircuitSolver`.
final class BranchAndBound {
  BranchAndBound(this.model, this.maxNodes, {required this.optimize})
    : _order = model.variableOrder(),
      _mask = List.filled(model.cellCount, -1),
      _chosen = List.filled(model.cellCount, -1),
      _parent = List.filled(model.cellCount, 0),
      _open = List.filled(model.cellCount, false),
      _bits = List.filled(model.cellCount, 0),
      _dist = List.filled(model.cellCount * 4, _inf) {
    for (var cell = 0; cell < model.cellCount; cell++) {
      if (model.options[cell].length == 1) {
        _assign(cell, 0);
      } else {
        _sumMinUnassigned += model.options[cell].first.cost;
      }
    }
  }

  static const int _inf = SearchModel.inf;
  static const int _pruned = -1;
  static const int _complete = -2;

  final SearchModel model;
  final int maxNodes;
  final bool optimize;

  final List<int> _order; // variable cells in search order
  final List<int> _mask; // assigned port mask or -1
  final List<int> _chosen; // assigned option index or -1

  // Scratch buffers reused across nodes.
  final List<int> _parent;
  final List<bool> _open;
  final List<int> _bits;
  final List<int> _dist;

  int _assignedCost = 0;
  int _sumMinUnassigned = 0;
  int _nodes = 0;
  bool _aborted = false;
  bool _stopped = false;
  int _best = _inf;
  int _rootBound = 0;
  Board? _bestBoard;

  SolveResult run() {
    _rootBound = _lowerBoundAtRoot();
    if (_rootBound >= _inf) {
      return const SolveResult(
        status: SolveStatus.unsolvable,
        nodesExplored: 1,
      );
    }
    _dfs(0);
    final solution = _bestBoard;
    if (solution == null) {
      return SolveResult(
        status: _aborted ? SolveStatus.unknown : SolveStatus.unsolvable,
        nodesExplored: _nodes,
      );
    }
    final proven = (!_aborted && !_stopped) || _best == _rootBound;
    return SolveResult(
      status: proven ? SolveStatus.optimal : SolveStatus.feasible,
      solution: solution,
      cost: _best,
      nodesExplored: _nodes,
    );
  }

  void _assign(int cell, int optionIndex) {
    final option = model.options[cell][optionIndex];
    _mask[cell] = option.mask;
    _chosen[cell] = optionIndex;
    _assignedCost += option.cost;
  }

  void _unassign(int cell) {
    _assignedCost -= model.options[cell][_chosen[cell]].cost;
    _mask[cell] = -1;
    _chosen[cell] = -1;
  }

  void _dfs(int depth) {
    if (_stopped) return;
    if (_nodes >= maxNodes) {
      _aborted = true;
      _stopped = true;
      return;
    }
    _nodes++;
    final base = _assignedCost + _sumMinUnassigned;
    final evaluation = _evaluate(_best - base);
    if (evaluation == _pruned) return;
    if (evaluation == _complete) {
      _recordSolution(base);
      return;
    }
    if (base + evaluation >= _best || depth >= _order.length) return;

    final cell = _order[depth];
    final options = model.options[cell];
    _sumMinUnassigned -= options.first.cost;
    for (var i = 0; i < options.length && !_stopped; i++) {
      _assign(cell, i);
      _dfs(depth + 1);
      _unassign(cell);
    }
    _sumMinUnassigned += options.first.cost;
  }

  /// [_pruned], [_complete] (every required receiver sealed and pure), or
  /// the extra lower-bound cost of the path relaxation, capped at [budget].
  int _evaluate(int budget) {
    _buildComponents();
    var satisfied = 0;
    var extra = 0;
    for (final r in model.receivers) {
      if (_mask[r.cell] >= 0) {
        final root = _find(r.cell);
        final bits = _bits[root];
        if (bits & ~r.bit != 0) return _pruned; // foreign channel: monotone
        if (!_open[root]) {
          if (bits != r.bit) return _pruned;
          satisfied++;
          continue;
        }
      }
      final cost = _pathCost(r, budget);
      if (cost >= _inf) return _pruned;
      if (cost > extra) extra = cost;
      if (extra >= budget) return extra;
    }
    return satisfied == model.receivers.length ? _complete : extra;
  }

  /// Union-find over assigned cells; a component is open when an assigned
  /// port faces an unassigned cell that could expose the matching side.
  void _buildComponents() {
    final cells = model.cellCount;
    for (var cell = 0; cell < cells; cell++) {
      _parent[cell] = cell;
      _open[cell] = false;
      _bits[cell] = 0;
    }
    for (var cell = 0; cell < cells; cell++) {
      final mask = _mask[cell];
      if (mask < 0) continue;
      for (var dir = 1; dir <= 2; dir++) {
        // East and south only, so each edge is visited once.
        final next = model.neighbour(cell, dir);
        if (next < 0 || _mask[next] < 0) continue;
        if (mask & (1 << dir) != 0 &&
            _mask[next] & (1 << ((dir + 2) % 4)) != 0) {
          _parent[_find(next)] = _find(cell);
        }
      }
    }
    for (var cell = 0; cell < cells; cell++) {
      final mask = _mask[cell];
      if (mask < 0) continue;
      final root = _find(cell);
      for (var dir = 0; dir < 4; dir++) {
        if (mask & (1 << dir) == 0) continue;
        final next = model.neighbour(cell, dir);
        if (next >= 0 &&
            _mask[next] < 0 &&
            model.exposable[next] & (1 << ((dir + 2) % 4)) != 0) {
          _open[root] = true;
        }
      }
    }
    for (final s in model.sources) {
      final mask = _mask[s.cell];
      if (mask >= 0 && mask & (1 << s.side) != 0) {
        _bits[_find(s.cell)] |= s.bit;
      }
    }
  }

  int _find(int cell) {
    var root = cell;
    while (_parent[root] != root) {
      root = _parent[root];
    }
    var current = cell;
    while (_parent[current] != root) {
      final next = _parent[current];
      _parent[current] = root;
      current = next;
    }
    return root;
  }

  int _pairCost(int cell, int a, int b) {
    final mask = _mask[cell];
    if (mask >= 0) {
      return mask & (1 << a) != 0 && mask & (1 << b) != 0 ? 0 : _inf;
    }
    return model.pairExtra[cell][a * 4 + b];
  }

  bool _canExpose(int cell, int dir) {
    final mask = _mask[cell];
    return (mask >= 0 ? mask : model.exposable[cell]) & (1 << dir) != 0;
  }

  /// Cheapest extra rotation cost of any route from receiver [r] to a
  /// source of its channel (Dijkstra over (cell, entry side) with bucket
  /// queues), or [_inf] if none exists. Stops early at [limit].
  int _pathCost(SearchTerminal r, int limit) {
    _dist.fillRange(0, _dist.length, _inf);
    final buckets = <List<int>>[];
    void push(int state, int d) {
      if (d >= _dist[state] || d >= limit) return;
      _dist[state] = d;
      while (buckets.length <= d) {
        buckets.add(<int>[]);
      }
      buckets[d].add(state);
    }

    var answer = _inf;
    push(r.cell * 4 + r.side, 0);
    for (var d = 0; d < buckets.length && d < answer; d++) {
      final bucket = buckets[d];
      for (var i = 0; i < bucket.length; i++) {
        final state = bucket[i];
        if (_dist[state] != d) continue;
        final cell = state ~/ 4;
        final entry = state % 4;
        for (final s in model.sourcesAt[cell]) {
          if (s.bit == r.bit && s.side != entry) {
            final total = d + _pairCost(cell, entry, s.side);
            if (total < answer) answer = total;
          }
        }
        for (var exit = 0; exit < 4; exit++) {
          if (exit == entry) continue;
          final next = model.neighbour(cell, exit);
          if (next < 0) continue;
          final back = (exit + 2) % 4;
          if (!_canExpose(next, back)) continue;
          final step = _pairCost(cell, entry, exit);
          if (step < _inf) push(next * 4 + back, d + step);
        }
      }
    }
    if (answer >= limit && limit < _inf) return limit;
    return answer;
  }

  int _lowerBoundAtRoot() {
    final base = _assignedCost + _sumMinUnassigned;
    final extra = _evaluate(_inf);
    if (extra == _pruned) return _inf;
    if (extra == _complete) return base;
    return base + extra;
  }

  void _recordSolution(int cost) {
    if (cost >= _best) return;
    final board = model.board;
    final tiles = [
      for (var cell = 0; cell < model.cellCount; cell++)
        board.tiles[cell].copyWith(
          orientation: model
              .options[cell][_chosen[cell] < 0 ? 0 : _chosen[cell]]
              .orientation,
        ),
    ];
    final solution = Board(rows: board.rows, cols: board.cols, tiles: tiles);
    if (!CircuitAnalyzer.analyze(model.puzzle.withBoard(solution)).isSolved) {
      throw StateError('Solver produced an unverified solution');
    }
    _best = cost;
    _bestBoard = solution;
    if (!optimize || _best == _rootBound) _stopped = true;
  }
}
