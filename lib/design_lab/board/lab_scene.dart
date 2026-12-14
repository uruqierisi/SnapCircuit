import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/features/gameplay/tutorial_captions.dart';
import 'package:snap_circuit/features/gameplay/tutorial_focus.dart';
import 'package:snap_circuit/game/board/board_scene.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/levels/level_definition.dart';
import 'package:snap_circuit/game/solver/witness_plan.dart';

/// A board state of a real campaign level, analysed by the real engine.
/// The design lab never computes connectivity itself.
final class LabScene implements BoardScene {
  /// Lab scenes keep the original device looks.
  @override
  int? get campaignLevel => null;

  LabScene._(this.level, this.puzzle, this.movesUsed)
    : analysis = CircuitAnalyzer.analyze(puzzle);

  /// The level's start board.
  factory LabScene.start(LevelDefinition level) =>
      LabScene._(level, level.puzzle, 0);

  final LevelDefinition level;
  @override
  final CircuitPuzzle puzzle;
  @override
  final CircuitAnalysis analysis;
  final int movesUsed;

  Board get board => puzzle.board;
  int get movesLeft => level.moveBudget - movesUsed;
  bool get solved => analysis.isSolved;

  /// Whether more than one channel is in play (symbols become visible).
  bool get multiChannel =>
      {for (final s in puzzle.sources) s.channel}.length > 1;

  /// The verified solution taps for the start board.
  List<GridPosition> solutionTaps() {
    final plan = WitnessPlanner.plan(
      level.puzzle,
      level.solution.board,
      movesLeft: level.moveBudget,
    );
    return switch (plan) {
      PlanReady(:final taps) => taps,
      _ => const [],
    };
  }

  /// The start board with the first [count] solution taps applied; a
  /// negative [count] leaves that many taps out.
  LabScene afterSolutionTaps(int count) {
    final taps = solutionTaps();
    final n = count < 0 ? taps.length + count : count;
    var scene = this;
    for (final p in taps.take(n.clamp(0, taps.length))) {
      scene = scene.tap(p);
    }
    return scene;
  }

  /// The scene after a player tap on [position] (locked and fixed tiles
  /// refuse and cost nothing, exactly like the game).
  LabScene tap(GridPosition position) => switch (board.rotate(position)) {
    Rotated(:final board) => LabScene._(
      level,
      puzzle.withBoard(board),
      movesUsed + 1,
    ),
    _ => this,
  };

  /// The production tutorial focus and caption, before the first move only.
  GridPosition? get tutorialCell => movesUsed == 0
      ? TutorialFocus.cellFor(level, puzzle, movesLeft: movesLeft)
      : null;

  String? get tutorialText =>
      movesUsed == 0 ? TutorialCaptions.forKey(level.tutorial) : null;

  /// Powered required devices over all required devices.
  (int, int) get devicesPowered =>
      (analysis.poweredRequiredCount, analysis.requiredReceiverIds.length);

  Set<Direction> get terminalSides => {
    for (final s in puzzle.sources) s.anchor.side,
    for (final r in puzzle.receivers) r.anchor.side,
  };

  static LabDevice deviceOf(DeviceKind kind) => DeviceModel.fromKind(kind);
}
