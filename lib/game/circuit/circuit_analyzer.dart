import 'dart:collection';

import 'package:snap_circuit/game/circuit/channel_id.dart';
import 'package:snap_circuit/game/circuit/circuit_analysis.dart';
import 'package:snap_circuit/game/circuit/circuit_puzzle.dart';
import 'package:snap_circuit/game/circuit/direction.dart';
import 'package:snap_circuit/game/circuit/terminal_anchor.dart';

/// Computes connectivity, power propagation and receiver states (GDD §11).
///
/// Pure and deterministic: the same puzzle always yields the same analysis.
abstract final class CircuitAnalyzer {
  /// Analyses [puzzle] in O(cells + terminals).
  static CircuitAnalysis analyze(CircuitPuzzle puzzle) {
    final board = puzzle.board;
    final rows = board.rows;
    final cols = board.cols;
    final ports = [for (final tile in board.tiles) tile.ports];

    int? neighbourIndex(int index, Direction direction) {
      final row = index ~/ cols + direction.rowDelta;
      final col = index % cols + direction.colDelta;
      if (row < 0 || row >= rows || col < 0 || col >= cols) return null;
      return row * cols + col;
    }

    // Reciprocal-port neighbours of a cell.
    Iterable<int> linked(int index) sync* {
      for (final direction in ports[index].directions) {
        final next = neighbourIndex(index, direction);
        if (next != null && ports[next].has(direction.opposite)) yield next;
      }
    }

    final componentOf = _labelComponents(ports.length, linked);
    final componentCount = componentOf.isEmpty
        ? 0
        : componentOf.reduce((a, b) => a > b ? a : b) + 1;
    final componentChannels = List.generate(
      componentCount,
      (_) => <ChannelId>{},
    );

    int indexOf(TerminalAnchor anchor) =>
        anchor.cell.row * cols + anchor.cell.col;
    bool faces(TerminalAnchor anchor) =>
        ports[indexOf(anchor)].has(anchor.side);

    final attachedSourceIds = <String>{};
    final seeds = <int>[];
    for (final source in puzzle.sources) {
      if (!faces(source.anchor)) continue;
      final index = indexOf(source.anchor);
      attachedSourceIds.add(source.id);
      componentChannels[componentOf[index]].add(source.channel);
      seeds.add(index);
    }

    final receiverStates = <String, ReceiverState>{};
    for (final receiver in puzzle.receivers) {
      final channels = faces(receiver.anchor)
          ? componentChannels[componentOf[indexOf(receiver.anchor)]]
          : const <ChannelId>{};
      receiverStates[receiver.id] = _stateFor(receiver.channel, channels);
    }

    return CircuitAnalysis(
      rows: rows,
      cols: cols,
      componentOfCell: componentOf,
      componentChannels: componentChannels,
      flowDepthOfCell: _flowDepths(ports.length, seeds, linked),
      attachedSourceIds: attachedSourceIds,
      receiverStates: receiverStates,
      requiredReceiverIds: {
        for (final r in puzzle.receivers)
          if (r.required) r.id,
      },
    );
  }

  /// Labels connected components with iterative BFS in row-major order.
  static List<int> _labelComponents(
    int cellCount,
    Iterable<int> Function(int) linked,
  ) {
    final componentOf = List.filled(cellCount, -1);
    var next = 0;
    final queue = Queue<int>();
    for (var start = 0; start < cellCount; start++) {
      if (componentOf[start] >= 0) continue;
      componentOf[start] = next;
      queue.add(start);
      while (queue.isNotEmpty) {
        final cell = queue.removeFirst();
        for (final neighbour in linked(cell)) {
          if (componentOf[neighbour] < 0) {
            componentOf[neighbour] = next;
            queue.add(neighbour);
          }
        }
      }
      next++;
    }
    return componentOf;
  }

  /// Multi-source BFS distances from the cells fed by attached sources.
  static List<int> _flowDepths(
    int cellCount,
    List<int> seeds,
    Iterable<int> Function(int) linked,
  ) {
    final depth = List.filled(cellCount, -1);
    final queue = Queue<int>();
    for (final seed in seeds) {
      if (depth[seed] < 0) {
        depth[seed] = 0;
        queue.add(seed);
      }
    }
    while (queue.isNotEmpty) {
      final cell = queue.removeFirst();
      for (final neighbour in linked(cell)) {
        if (depth[neighbour] < 0) {
          depth[neighbour] = depth[cell] + 1;
          queue.add(neighbour);
        }
      }
    }
    return depth;
  }

  static ReceiverState _stateFor(ChannelId own, Set<ChannelId> reaching) {
    if (reaching.isEmpty) return ReceiverState.unpowered;
    if (!reaching.contains(own)) return ReceiverState.wrongChannel;
    return reaching.length == 1
        ? ReceiverState.powered
        : ReceiverState.conflicted;
  }
}
