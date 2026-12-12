import 'package:snap_circuit/game/circuit/direction.dart';

/// The shape of a circuit tile (GDD §9). Orientation 0 exposes [basePorts].
enum TileType {
  /// Two opposite ports; vertical at orientation 0.
  straight('S', 2),

  /// Two adjacent ports; north + east at orientation 0.
  corner('C', 4),

  /// Three ports (T-junction); north + east + south at orientation 0.
  tee('T', 4),

  /// Four ports joined in one junction. Rotation never changes it.
  cross('X', 1),

  /// Empty or blocked cell. Never conducts.
  empty('E', 1);

  const TileType(this.code, this.period);

  /// Letter used in level files.
  final String code;

  /// Number of quarter turns after which the ports repeat (1, 2 or 4).
  final int period;

  /// Ports exposed at orientation 0.
  PortMask get basePorts => switch (this) {
    TileType.straight => PortMask.of(const [Direction.north, Direction.south]),
    TileType.corner => PortMask.of(const [Direction.north, Direction.east]),
    TileType.tee => PortMask.of(const [
      Direction.north,
      Direction.east,
      Direction.south,
    ]),
    TileType.cross => PortMask.all,
    TileType.empty => PortMask.none,
  };

  /// Parses a [code] produced by [TileType.code].
  ///
  /// Throws a [FormatException] for anything else.
  static TileType fromCode(String code) {
    for (final type in values) {
      if (type.code == code) return type;
    }
    throw FormatException('Unknown tile type code', code);
  }
}

/// One immutable board cell: a [type], a logical [orientation] and a lock.
///
/// [orientation] counts clockwise quarter turns and is the source of truth
/// for connectivity. Visual rotation is animation only (GDD §8.3).
///
/// The orientation is stored in canonical form (`raw % type.period`), so
/// tiles exposing the same ports with the same lock are equal: a straight
/// at 1 equals a straight at 3, and a cross is always at 0.
final class Tile {
  /// Creates a tile. Throws a [RangeError] if [orientation] is outside 0–3.
  Tile(this.type, {int orientation = 0, this.locked = false})
    : orientation = _canonical(type, orientation);

  static int _canonical(TileType type, int orientation) {
    RangeError.checkValueInInterval(orientation, 0, 3, 'orientation');
    return orientation % type.period;
  }

  /// An empty cell.
  Tile.empty() : this(TileType.empty);

  final TileType type;
  final int orientation;
  final bool locked;

  /// Ports exposed in the current orientation.
  PortMask get ports => type.basePorts.rotatedClockwise(orientation);

  /// Whether a player tap may rotate this tile at all.
  bool get isRotatable => !locked && type != TileType.empty;

  /// Whether a rotation would change the tile's ports. Taps on tiles where
  /// this is false never cost a move (GDD §9.4–9.6).
  bool get rotatesMeaningfully => isRotatable && type.period > 1;

  /// This tile turned 90° clockwise. Lock state is not checked here; use
  /// `Board.rotate` for rule-checked player rotations.
  Tile rotatedClockwise() => copyWith(orientation: (orientation + 1) % 4);

  /// Number of distinct port masks a player can produce by tapping: 1 for
  /// locked, cross and empty tiles, otherwise the type's period.
  int get _playablePeriod => rotatesMeaningfully ? type.period : 1;

  /// Clockwise player taps needed to show [target]'s ports.
  ///
  /// Returns 0 if the tile already shows [target], and null if no tap
  /// sequence can produce it (including any change to a locked tile).
  int? turnsToReach(PortMask target) {
    for (var turns = 0; turns < _playablePeriod; turns++) {
      if (type.basePorts.rotatedClockwise(orientation + turns) == target) {
        return turns;
      }
    }
    return null;
  }

  /// The distinct port masks a player can produce by tapping, starting with
  /// the current ports, in tap order. Locked tiles only list their ports.
  List<PortMask> get reachablePorts => [
    for (var turns = 0; turns < _playablePeriod; turns++)
      type.basePorts.rotatedClockwise(orientation + turns),
  ];

  Tile copyWith({int? orientation, bool? locked}) => Tile(
    type,
    orientation: orientation ?? this.orientation,
    locked: locked ?? this.locked,
  );

  /// Compact token used in level files, e.g. `C2` or `S1L`.
  String get token => '${type.code}$orientation${locked ? 'L' : ''}';

  @override
  bool operator ==(Object other) =>
      other is Tile &&
      other.type == type &&
      other.orientation == orientation &&
      other.locked == locked;

  @override
  int get hashCode => Object.hash(type, orientation, locked);

  @override
  String toString() => 'Tile($token)';
}
