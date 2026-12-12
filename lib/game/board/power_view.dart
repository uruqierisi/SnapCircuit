import 'package:snap_circuit/game/circuit/circuit.dart';

/// How one tile looks electrically, derived only from [CircuitAnalysis]
/// (rendering never computes connectivity, ARCHITECTURE §4).
final class TilePower {
  const TilePower({
    required this.channel,
    required this.shorted,
    required this.depth,
    required this.outward,
    this.inward = const {},
  });

  static const TilePower off = TilePower(
    channel: null,
    shorted: false,
    depth: null,
    outward: {},
  );

  /// The single channel powering the tile, or null (off or shorted).
  final int? channel;

  /// More than one channel reaches the tile (short circuit).
  final bool shorted;

  /// Distance from the nearest source, in tiles.
  final int? depth;

  /// Ports through which energy flows out of the tile (towards deeper tiles
  /// or devices). Energy flows in through the other connected ports.
  final Set<Direction> outward;

  /// Ports through which energy enters (from shallower tiles or a source).
  final Set<Direction> inward;

  bool get isPowered => channel != null;

  @override
  bool operator ==(Object other) =>
      other is TilePower &&
      other.channel == channel &&
      other.shorted == shorted &&
      other.depth == depth &&
      other.outward.length == outward.length &&
      other.outward.containsAll(outward) &&
      other.inward.length == inward.length &&
      other.inward.containsAll(inward);

  @override
  int get hashCode => Object.hash(channel, shorted, depth, outward.length);
}

/// Electrical view of a whole puzzle state.
final class PowerView {
  PowerView._(
    this.tiles,
    this.receivers,
    this.sources,
    this.solved,
    this.links,
  );

  /// Builds the view of [puzzle] from its [analysis].
  factory PowerView.of(CircuitPuzzle puzzle, CircuitAnalysis analysis) {
    final board = puzzle.board;
    final receiverSides = <TerminalAnchor>{
      for (final r in puzzle.receivers) r.anchor,
    };
    final sourceSides = <TerminalAnchor>{
      for (final s in puzzle.sources)
        if (analysis.attachedSourceIds.contains(s.id)) s.anchor,
    };
    final anchors = <TerminalAnchor>{
      for (final s in puzzle.sources) s.anchor,
      for (final r in puzzle.receivers) r.anchor,
    };
    final links = <GridPosition, Set<Direction>>{};
    final tiles = <GridPosition, TilePower>{};
    for (final p in board.positions) {
      links[p] = Set.unmodifiable({
        for (final d in board.tileAt(p).ports.directions)
          if (board.contains(p.step(d))
              ? board.connects(p, d)
              : anchors.contains(TerminalAnchor(p, d)))
            d,
      });
      final channels = analysis.channelsAt(p);
      final depth = analysis.flowDepthAt(p);
      if (channels.isEmpty) {
        tiles[p] = TilePower.off;
        continue;
      }
      final outward = <Direction>{};
      final inward = <Direction>{};
      for (final d in board.tileAt(p).ports.directions) {
        final next = p.step(d);
        if (board.contains(next)) {
          final nextDepth = analysis.flowDepthAt(next);
          if (!board.connects(p, d) || depth == null || nextDepth == null) {
            continue;
          }
          if (nextDepth > depth) outward.add(d);
          if (nextDepth < depth) inward.add(d);
        } else if (receiverSides.contains(TerminalAnchor(p, d))) {
          outward.add(d);
        } else if (sourceSides.contains(TerminalAnchor(p, d))) {
          inward.add(d);
        }
      }
      tiles[p] = TilePower(
        channel: channels.length == 1 ? channels.single.value : null,
        shorted: channels.length > 1,
        depth: depth,
        outward: outward,
        inward: inward,
      );
    }
    return PowerView._(
      Map.unmodifiable(tiles),
      Map.unmodifiable({
        for (final r in puzzle.receivers) r.id: analysis.receiverState(r.id),
      }),
      Set.unmodifiable(analysis.attachedSourceIds),
      analysis.isSolved,
      Map.unmodifiable(links),
    );
  }

  final Map<GridPosition, TilePower> tiles;
  final Map<String, ReceiverState> receivers;

  /// Sources whose cell accepts their power.
  final Set<String> sources;
  final bool solved;

  /// Per tile, the directions in which it connects to a neighbour or a
  /// terminal (from the engine's reciprocal connectivity).
  final Map<GridPosition, Set<Direction>> links;

  TilePower at(GridPosition p) => tiles[p] ?? TilePower.off;
}
