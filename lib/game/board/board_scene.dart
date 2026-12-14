import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/game/progression/device_unlocks.dart';

/// What the board renderer draws: a puzzle and the engine's analysis of
/// it. The renderer never computes connectivity itself (ARCHITECTURE §4).
abstract interface class BoardScene {
  CircuitPuzzle get puzzle;

  /// The engine's analysis of [puzzle].
  CircuitAnalysis get analysis;

  /// Campaign level number, which picks expansion device looks (Phase 17,
  /// D-072); null for daily challenges and previews (original looks).
  int? get campaignLevel;
}

/// Derived views every renderer uses.
extension BoardSceneView on BoardScene {
  Board get board => puzzle.board;

  /// Board edges that carry a source or a receiver.
  Set<Direction> get terminalSides => {
    for (final s in puzzle.sources) s.anchor.side,
    for (final r in puzzle.receivers) r.anchor.side,
  };

  /// Whether more than one channel is in play (channel badges show).
  bool get multiChannel =>
      {for (final s in puzzle.sources) s.channel}.length > 1;

  /// The device model drawn for [receiver] (presentation only).
  DeviceModel modelOf(Receiver receiver) => DeviceUnlocks.boardModel(
    receiver.kind,
    campaignLevel,
    puzzle.receivers.indexOf(receiver),
  );
}

/// A [BoardScene] of one puzzle state, analysed once.
final class PuzzleScene implements BoardScene {
  PuzzleScene(this.puzzle, {this.campaignLevel})
    : analysis = CircuitAnalyzer.analyze(puzzle);

  @override
  final int? campaignLevel;

  @override
  final CircuitPuzzle puzzle;

  @override
  final CircuitAnalysis analysis;
}
