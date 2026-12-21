import 'package:snap_circuit/game/circuit/circuit.dart';

/// How strongly one accepted move should be felt (Phase 18F, brief §7.3).
///
/// Derived only from the engine's analysis before and after the move, so
/// the feedback can never claim power the circuit does not have.
enum ConnectionTier {
  /// Nothing newly powered (a turn on a dark tile, or a break).
  none,

  /// A short new connection: a precise snap and a small pulse.
  small,

  /// A longer run, or one device switched on: travelling energy.
  long,

  /// Several devices switched on by one move: a coordinated wave.
  multi,

  /// The move completed the circuit.
  complete,
}

/// What one accepted move changed in the powered network.
final class ConnectionChange {
  const ConnectionChange({
    required this.tier,
    required this.newTiles,
    required this.lostTiles,
    required this.newDevices,
    required this.lostDevices,
    required this.depth,
  });

  final ConnectionTier tier;

  /// Tiles that carry power now and did not before.
  final int newTiles;

  /// Tiles that lost power.
  final int lostTiles;

  /// Receivers (by id) powered now that were not powered before.
  final List<String> newDevices;

  /// Receivers that were powered and are not any more.
  final List<String> lostDevices;

  /// Flow-depth span of the newly powered run (how far the energy
  /// travels), 0 when nothing new.
  final int depth;

  /// A move that switched on at least three previously unpowered devices
  /// (POWER SURGE!, brief §9).
  bool get isSurge => newDevices.length >= surgeDevices;

  static const int surgeDevices = 3;

  /// Newly powered tiles from which a run counts as long.
  static const int longRun = 4;

  /// Classifies the move from [before] (null: the first state of an
  /// attempt, nothing is "new") to [after] on [puzzle].
  static ConnectionChange between(
    CircuitAnalysis? before,
    CircuitAnalysis after,
    CircuitPuzzle puzzle,
  ) {
    if (before == null) {
      return const ConnectionChange(
        tier: ConnectionTier.none,
        newTiles: 0,
        lostTiles: 0,
        newDevices: [],
        lostDevices: [],
        depth: 0,
      );
    }
    var gained = 0;
    var lost = 0;
    int? low;
    int? high;
    for (final pos in puzzle.board.positions) {
      final was = before.isPowered(pos);
      final now = after.isPowered(pos);
      if (now && !was) {
        gained++;
        final d = after.flowDepthAt(pos);
        if (d != null) {
          low = low == null || d < low ? d : low;
          high = high == null || d > high ? d : high;
        }
      } else if (was && !now) {
        lost++;
      }
    }
    bool on(CircuitAnalysis a, Receiver r) =>
        a.receiverState(r.id) == ReceiverState.powered;
    final newDevices = [
      for (final r in puzzle.receivers)
        if (on(after, r) && !on(before, r)) r.id,
    ];
    final lostDevices = [
      for (final r in puzzle.receivers)
        if (on(before, r) && !on(after, r)) r.id,
    ];
    final span = low == null || high == null ? 0 : high - low + 1;
    final tier = after.isSolved && !before.isSolved
        ? ConnectionTier.complete
        : newDevices.length >= 2
        ? ConnectionTier.multi
        : newDevices.length == 1 || gained >= longRun
        ? ConnectionTier.long
        : gained > 0
        ? ConnectionTier.small
        : ConnectionTier.none;
    return ConnectionChange(
      tier: tier,
      newTiles: gained,
      lostTiles: lost,
      newDevices: newDevices,
      lostDevices: lostDevices,
      depth: span,
    );
  }
}
