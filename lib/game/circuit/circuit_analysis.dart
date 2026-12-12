import 'package:snap_circuit/game/circuit/channel_id.dart';
import 'package:snap_circuit/game/circuit/grid_position.dart';

/// Electrical state of one receiver, derived from logical connectivity.
enum ReceiverState {
  /// No source reaches the receiver, or its cell does not face it.
  unpowered,

  /// Exactly the receiver's own channel reaches it.
  powered,

  /// Only other channels reach it.
  wrongChannel,

  /// Its own channel and at least one other channel meet (short circuit).
  conflicted,
}

/// Immutable result of analysing a circuit. Create with `CircuitAnalyzer`.
///
/// Powered state is never stored on tiles; it is always read from here.
final class CircuitAnalysis {
  CircuitAnalysis({
    required this.rows,
    required this.cols,
    required List<int> componentOfCell,
    required List<Set<ChannelId>> componentChannels,
    required List<int> flowDepthOfCell,
    required Set<String> attachedSourceIds,
    required Map<String, ReceiverState> receiverStates,
    required Set<String> requiredReceiverIds,
  }) : assert(componentOfCell.length == rows * cols, 'one entry per cell'),
       assert(flowDepthOfCell.length == rows * cols, 'one entry per cell'),
       assert(requiredReceiverIds.isNotEmpty, 'a puzzle has a requirement'),
       _componentOf = List.unmodifiable(componentOfCell),
       _componentChannels = List.unmodifiable([
         for (final channels in componentChannels)
           Set<ChannelId>.unmodifiable(
             channels.toList()..sort((a, b) => a.value.compareTo(b.value)),
           ),
       ]),
       _flowDepth = List.unmodifiable(flowDepthOfCell),
       attachedSourceIds = Set.unmodifiable(attachedSourceIds),
       receiverStates = Map.unmodifiable(receiverStates),
       requiredReceiverIds = Set.unmodifiable(requiredReceiverIds);

  final int rows;
  final int cols;
  final List<int> _componentOf;
  final List<Set<ChannelId>> _componentChannels;
  final List<int> _flowDepth;

  /// Sources whose boundary cell faces them and therefore feed the board.
  final Set<String> attachedSourceIds;

  /// State of every receiver, in the puzzle's receiver order.
  final Map<String, ReceiverState> receiverStates;

  /// Receivers that must be powered to win.
  final Set<String> requiredReceiverIds;

  /// Number of connected components (empty cells count as their own).
  int get componentCount => _componentChannels.length;

  /// Component index of the cell at [position] (0-based, row-major order of
  /// first appearance, so it is deterministic).
  int componentAt(GridPosition position) => _componentOf[_index(position)];

  /// Channels reaching the cell at [position], in ascending id order.
  /// Empty means unpowered.
  Set<ChannelId> channelsAt(GridPosition position) =>
      _componentChannels[componentAt(position)];

  /// Whether any source reaches the cell at [position].
  bool isPowered(GridPosition position) => channelsAt(position).isNotEmpty;

  /// Whether different channels meet in the cell's component.
  bool isShorted(GridPosition position) => channelsAt(position).length > 1;

  /// Hops from the nearest attached source to [position], or null if the
  /// cell is unpowered. Drives the electricity animation order.
  int? flowDepthAt(GridPosition position) {
    final depth = _flowDepth[_index(position)];
    return depth < 0 ? null : depth;
  }

  /// State of the receiver with [id]. Throws an [ArgumentError] if unknown.
  ReceiverState receiverState(String id) =>
      receiverStates[id] ?? (throw ArgumentError.value(id, 'id', 'Unknown'));

  /// Required receivers that are currently powered.
  int get poweredRequiredCount => requiredReceiverIds
      .where((id) => receiverStates[id] == ReceiverState.powered)
      .length;

  /// Whether every required receiver is powered (GDD §13).
  bool get isSolved => poweredRequiredCount == requiredReceiverIds.length;

  int _index(GridPosition position) {
    if (position.row < 0 ||
        position.row >= rows ||
        position.col < 0 ||
        position.col >= cols) {
      throw RangeError('$position is outside the ${rows}x$cols board');
    }
    return position.row * cols + position.col;
  }
}
