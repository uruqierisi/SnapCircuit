/// Compass directions on the board grid. Row 0 is the top row.
///
/// The bit values form the port bitmask used everywhere in the engine
/// (GDD §8.3): north = 1, east = 2, south = 4, west = 8.
enum Direction {
  north(1, -1, 0),
  east(2, 0, 1),
  south(4, 1, 0),
  west(8, 0, -1);

  const Direction(this.bit, this.rowDelta, this.colDelta);

  /// Bit of this direction inside a [PortMask].
  final int bit;

  /// Row offset of the neighbouring cell in this direction.
  final int rowDelta;

  /// Column offset of the neighbouring cell in this direction.
  final int colDelta;

  /// The direction pointing back toward this one.
  Direction get opposite => values[(index + 2) % 4];

  /// This direction after [quarterTurns] clockwise quarter turns.
  Direction rotatedClockwise([int quarterTurns = 1]) =>
      values[(index + quarterTurns) % 4];

  /// Single-letter code used in level files and debug output.
  String get code => switch (this) {
    Direction.north => 'N',
    Direction.east => 'E',
    Direction.south => 'S',
    Direction.west => 'W',
  };

  /// Parses a [code] produced by [Direction.code].
  ///
  /// Throws a [FormatException] for anything else.
  static Direction fromCode(String code) => switch (code) {
    'N' => Direction.north,
    'E' => Direction.east,
    'S' => Direction.south,
    'W' => Direction.west,
    _ => throw FormatException('Unknown direction code', code),
  };
}

/// A set of tile ports encoded as a 4-bit mask (see [Direction.bit]).
extension type const PortMask._(int bits) {
  /// Creates a mask from raw [bits]. Only the values 0–15 are valid.
  factory PortMask(int bits) {
    if (bits < 0 || bits > fullBits) {
      throw RangeError.range(bits, 0, fullBits, 'bits');
    }
    return PortMask._(bits);
  }

  /// Creates a mask containing exactly [directions].
  factory PortMask.of(Iterable<Direction> directions) =>
      PortMask._(directions.fold(0, (bits, d) => bits | d.bit));

  static const int fullBits = 15;

  /// No ports.
  static const PortMask none = PortMask._(0);

  /// All four ports.
  static const PortMask all = PortMask._(fullBits);

  /// Whether this mask exposes a port toward [direction].
  bool has(Direction direction) => bits & direction.bit != 0;

  /// Number of exposed ports.
  int get count {
    var n = 0;
    for (final d in Direction.values) {
      if (has(d)) n++;
    }
    return n;
  }

  /// The exposed ports in N, E, S, W order.
  Iterable<Direction> get directions => Direction.values.where(has);

  /// This mask after [quarterTurns] clockwise quarter turns.
  PortMask rotatedClockwise([int quarterTurns = 1]) {
    final turns = quarterTurns % 4;
    if (turns == 0) return this;
    final rotated = (bits << turns) | (bits >> (4 - turns));
    return PortMask._(rotated & fullBits);
  }
}
