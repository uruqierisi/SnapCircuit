import 'dart:math' as math;

import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/levels/levels.dart';

/// Per-tile-type counts of a board (all cells, locked ones included).
final class TileCounts {
  const TileCounts({
    required this.straights,
    required this.corners,
    required this.tees,
    required this.crosses,
    required this.empties,
    required this.locked,
  });

  /// Counts the tiles of [board].
  factory TileCounts.of(Board board) {
    int count(TileType type) => board.tiles.where((t) => t.type == type).length;
    return TileCounts(
      straights: count(TileType.straight),
      corners: count(TileType.corner),
      tees: count(TileType.tee),
      crosses: count(TileType.cross),
      empties: count(TileType.empty),
      locked: board.tiles.where((t) => t.locked).length,
    );
  }

  final int straights;
  final int corners;
  final int tees;
  final int crosses;
  final int empties;
  final int locked;

  /// Non-empty cells.
  int get circuitTiles => straights + corners + tees + crosses;

  /// Tiles that are not plain straights: corners, tees and crosses.
  int get nonStraight => corners + tees + crosses;

  /// Branching tiles: tees and crosses (three or four ports).
  int get branching => tees + crosses;

  /// Vector used for near-duplicate comparison.
  List<int> get vector => [straights, corners, tees, crosses, empties, locked];
}

/// Bits of orientation choice on [board]: the sum of log2(distinct port
/// masks) over the tiles a tap can change (straight 1 bit, corner and tee
/// 2 bits; crosses, empty and locked cells 0). log2 of the raw search space.
double searchBitsOf(Board board) {
  var bits = 0.0;
  for (final tile in board.tiles) {
    if (tile.rotatesMeaningfully) bits += _log2(tile.type.period);
  }
  return bits;
}

/// [searchBitsOf] restricted to tiles that carry power in [solution]: the
/// choices that matter for the intended circuit.
double circuitBitsOf(CircuitPuzzle puzzle, Board solution) {
  final analysis = CircuitAnalyzer.analyze(puzzle.withBoard(solution));
  var bits = 0.0;
  for (final position in solution.positions) {
    final tile = puzzle.board.tileAt(position);
    if (tile.rotatesMeaningfully && analysis.isPowered(position)) {
      bits += _log2(tile.type.period);
    }
  }
  return bits;
}

/// Tiles whose ports differ between [start] and [solution] (each needs at
/// least one rotation). Rotations in total are `rotationCost`.
int tilesToTurnOf(Board start, Board solution) {
  var n = 0;
  for (var i = 0; i < start.cellCount; i++) {
    if (start.tiles[i].ports != solution.tiles[i].ports) n++;
  }
  return n;
}

double _log2(int x) => math.log(x) / math.ln2;

/// Every difficulty-relevant fact the audit keeps about one level. Small
/// and flat, so 10,000 of them stay cheap after their segments are gone.
final class LevelAudit {
  const LevelAudit({
    required this.number,
    required this.size,
    required this.tiles,
    required this.sources,
    required this.receivers,
    required this.channels,
    required this.cost,
    required this.costProven,
    required this.solverStatus,
    required this.solverNodes,
    required this.budget,
    required this.tilesToTurn,
    required this.poweredTiles,
    required this.poweredJunctions,
    required this.searchBits,
    required this.circuitBits,
    required this.score,
  });

  /// Measures [level] from its stored start, solution and metadata.
  factory LevelAudit.of(LevelDefinition level) {
    final puzzle = level.puzzle;
    final solution = level.solution.board;
    return LevelAudit(
      number: level.number,
      size: puzzle.board.rows,
      tiles: TileCounts.of(puzzle.board),
      sources: puzzle.sources.length,
      receivers: puzzle.receivers.where((r) => r.required).length,
      channels: {for (final s in puzzle.sources) s.channel}.length,
      cost: level.solution.cost,
      costProven: level.solution.costIsProvenMinimum,
      solverStatus: level.validation.solverStatus,
      solverNodes: level.validation.solverNodes,
      budget: level.moveBudget,
      tilesToTurn: tilesToTurnOf(puzzle.board, solution),
      poweredTiles: level.metrics.circuitTiles,
      poweredJunctions: level.metrics.junctions,
      searchBits: searchBitsOf(puzzle.board),
      circuitBits: circuitBitsOf(puzzle, solution),
      score: level.metrics.score,
    );
  }

  final int number;

  /// Board side (all campaign boards are square).
  final int size;
  final TileCounts tiles;
  final int sources;

  /// Required receivers (devices).
  final int receivers;
  final int channels;

  /// Rotations (taps) in the stored, verified solution.
  final int cost;

  /// True only when the solver proved [cost] minimal.
  final bool costProven;

  /// Stored solver result on the start board: optimal, feasible, unknown.
  final String solverStatus;
  final int solverNodes;
  final int budget;
  final int tilesToTurn;
  final int poweredTiles;
  final int poweredJunctions;
  final double searchBits;
  final double circuitBits;

  /// `DifficultyMetrics.score`, the campaign's own composite.
  final int score;

  int get world => CampaignStructure.worldOf(number);
  int get sector => CampaignStructure.sectorOf(number);

  /// Last digit of the level number (wave slot from level 101 on).
  int get waveSlot => number % 10;

  /// Spare moves beyond the stored solution.
  int get slack => budget - cost;

  /// Share of the move budget the stored solution uses.
  double get pressure => cost / budget;

  /// Average taps per tile that must turn.
  double get tapsPerTile => tilesToTurn == 0 ? 0 : cost / tilesToTurn;

  /// The search budget ran out with no solution: the stored witness is
  /// verified, its optimality is not.
  bool get budgetExhausted => solverStatus == 'unknown';

  /// Coarse "what the player sees" signature.
  String get shape => '${size}x$size r$receivers c$channels';

  /// Structural signature: shape plus the exact tile-type multiset.
  String get signature => '$shape ${tiles.vector.join('/')}';
}
