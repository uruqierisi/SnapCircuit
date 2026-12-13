import 'package:flutter/widgets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/design_lab/signature/sig_boosters.dart';
import 'package:snap_circuit/design_lab/signature/sig_scenes.dart';
import 'package:snap_circuit/design_lab/signature/sig_screen.dart';
import 'package:snap_circuit/design_lab/signature/sig_showcase_screens.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// One named Concept D preview state.
final class SigShot {
  const SigShot(
    this.name,
    this.title,
    this.build, {
    this.settle = const Duration(milliseconds: 1200),
  });

  /// Evidence file stem, e.g. `05_l50`.
  final String name;
  final String title;
  final Widget Function(SignaturePalette p) build;

  /// How long the state animates before it is captured.
  final Duration settle;
}

/// The Concept D evidence catalogue. The lab's preview menu and the
/// on-device evidence test both use it, so the owner sees exactly what was
/// captured.
final class SigShowcase {
  SigShowcase(this.scenes);

  final SigScenes scenes;

  /// The usual tray for level [n] (stock counts are preview values).
  static List<SigTool> tray(int n, {LabBooster? selected}) => [
    for (final (b, count) in const [
      (LabBooster.hammer, 1),
      (LabBooster.hint, 2),
      (LabBooster.freeTurn, 0),
      (LabBooster.undo, 3),
      (LabBooster.shuffle, 1),
    ])
      SigTool.at(b, n, count, selected: b == selected),
  ];

  static Widget screen(
    SignaturePalette p,
    LabScene s, {
    SigOverlay overlay = SigOverlay.none,
    bool tray = true,
    LabBooster? selected,
    int lives = 5,
    double heartLoss = 0,
    String? caption,
    GridPosition? selectedCell,
  }) => SigScreen(
    palette: p,
    scene: s,
    overlay: overlay,
    lives: lives,
    heartLoss: heartLoss,
    caption: caption,
    tools: tray ? SigShowcase.tray(s.level.number, selected: selected) : null,
    selected: selectedCell,
  );

  List<SigShot> shots() {
    final sc = scenes;
    final multi = sc.multiChannelLevel;
    final locked = sc.lockedLevel;
    SigShot level(String id, int n) =>
        SigShot('${id}_l$n', 'Level $n', (p) => screen(p, sc.start(n)));
    return [
      level('01', 1),
      level('01b', 5),
      level('02', 10),
      level('02b', 16),
      level('03', 20),
      level('04', 36),
      level('05', 50),
      level('06', 64),
      level('07', 75),
      level('08', 100),
      SigShot(
        '09_partial',
        'Partially powered (L20)',
        (p) => screen(p, sc.partial(20, 0.5)),
      ),
      SigShot(
        '10_multichannel',
        'Multiple channels (L$multi)',
        (p) => screen(p, sc.nearly(multi, spare: 2)),
      ),
      SigShot(
        '11_fully_powered',
        'Fully powered (L64)',
        (p) => screen(p, sc.solved(64)),
      ),
      SigShot(
        '12_locked',
        'Locked tiles (L$locked)',
        (p) => screen(p, sc.partial(locked, 0.4)),
      ),
      SigShot(
        '13_low_moves',
        'Low moves (L36)',
        (p) => screen(p, sc.lowMoves(36, 2)),
      ),
      SigShot(
        '13b_last_move',
        'Last move (L36)',
        (p) => screen(p, sc.lowMoves(36, 1)),
      ),
      SigShot(
        '14_booster_selected',
        'Booster selected: Hammer (L36)',
        (p) => screen(
          p,
          sc.partial(36, 0.3),
          selected: LabBooster.hammer,
          selectedCell: sc.partial(36, 0.3).solutionTaps().last,
          caption: 'HAMMER · tap a wrong tile to snap it right',
        ),
      ),
      SigShot(
        '15_victory',
        'Victory (L20)',
        (p) => screen(p, sc.solved(20), overlay: SigOverlay.victory),
        settle: const Duration(milliseconds: 1600),
      ),
      SigShot(
        '16_failure',
        'Out of moves (L20)',
        (p) => screen(p, sc.outOfMoves(20), overlay: SigOverlay.failure),
      ),
      SigShot(
        '17_heart_loss',
        'Heart loss on retry (L20)',
        (p) => screen(
          p,
          sc.outOfMoves(20),
          overlay: SigOverlay.heartLoss,
          heartLoss: 0.55,
        ),
      ),
      ...SigShowcaseScreens.shots(sc),
    ];
  }
}
