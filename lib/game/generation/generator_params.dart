/// Shape and mechanics of one generated puzzle (GDD §16.1).
final class GeneratorParams {
  const GeneratorParams({
    required this.rows,
    required this.cols,
    required this.receivers,
    this.channels = 1,
    this.allowTee = true,
    this.allowCross = false,
    this.lockedTiles = 0,
    this.emptyCells = 0,
    this.minCost = 1,
    this.maxCost = 1 << 20,
  });

  final int rows;
  final int cols;

  /// Total required receivers, spread round-robin over [channels].
  final int receivers;

  /// Number of independent source channels (one source each).
  final int channels;

  /// Whether T-junctions may appear (needed for several receivers per
  /// channel).
  final bool allowTee;

  /// Whether cross junctions may appear.
  final bool allowCross;

  /// Tiles locked in their solved orientation.
  final int lockedTiles;

  /// Cells left empty (never on a circuit path).
  final int emptyCells;

  /// Accepted range of the solved rotation cost.
  final int minCost;
  final int maxCost;

  /// Problems that make these parameters impossible, empty when valid.
  List<String> get problems => [
    if (rows < 1 || cols < 1) 'board must be at least 1x1',
    if (channels < 1) 'needs at least one channel',
    if (receivers < channels) 'every channel needs a receiver',
    if (!allowTee && receivers > channels)
      'several receivers per channel need tee junctions',
    if (lockedTiles < 0 || emptyCells < 0) 'counts must not be negative',
    if (minCost > maxCost) 'minCost exceeds maxCost',
    if (channels + receivers > 2 * (rows + cols))
      'more terminals than boundary sides',
  ];
}
