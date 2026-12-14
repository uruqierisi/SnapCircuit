import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/design_lab/signature/sig_scenes.dart';
import 'package:snap_circuit/design_lab/signature/sig_screen.dart';
import 'package:snap_circuit/design_lab/signature/sig_showcase.dart';
import 'package:snap_circuit/game/board/sig_board_game.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_failure.dart';
import 'package:snap_circuit/shared/signature/sig_moves_emblem.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

import '../helpers/pump_app.dart';
import '../helpers/real_fonts.dart';

Future<void> _show(WidgetTester tester, Widget child, Size size) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: child),
    ),
  );
  await pumpFrames(tester, total: const Duration(milliseconds: 300));
}

final _game = find.byWidgetPredicate((w) => w is GameWidget).first;

Rect _board(WidgetTester tester) => tester.getRect(_game);

/// Screen point of the centre of tile [p] in the board widget.
Offset _tile(WidgetTester tester, SigScreen screen, GridPosition p) {
  final r = _board(tester);
  final s = screen.scene;
  final l = SigBoardGame.layoutFor(s, r.width, r.height);
  return r.topLeft + l.tileRect(p).center;
}

void main() {
  setUpAll(loadRealFonts);
  final scenes = SigScenes(bundledCampaign());
  const p = SignaturePalette.light;
  const standard = Size(393, 851);

  group('every Concept D preview renders without overflow', () {
    final shots = SigShowcase(scenes).shots();
    for (final shot in shots) {
      for (final (size, name) in const [
        (Size(320, 568), 'compact'),
        (Size(412, 915), 'tall'),
      ]) {
        for (final palette in const [
          SignaturePalette.light,
          SignaturePalette.darkMode,
        ]) {
          testWidgets('${shot.name} ${palette.dark ? 'dark' : 'light'} $name', (
            tester,
          ) async {
            await _show(tester, shot.build(palette), size);
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  });

  group('result panels never cover the board or its devices', () {
    for (final (size, name) in const [
      (Size(320, 568), 'compact'),
      (Size(393, 851), 'standard'),
      (Size(412, 915), 'tall'),
      (Size(600, 960), 'large'),
    ]) {
      for (final n in const [1, 20, 64, 100]) {
        testWidgets('level $n, $name', (tester) async {
          final sizes = <Size>{};
          for (final o in SigOverlay.values) {
            final scene = o == SigOverlay.victory
                ? scenes.solved(n)
                : scenes.outOfMoves(n);
            await _show(tester, SigShowcase.screen(p, scene, overlay: o), size);
            final box = tester.renderObject<RenderBox>(_game);
            // The board widget keeps its size: no layout shift.
            sizes.add(box.size);
            final panel = switch (o) {
              SigOverlay.none => null,
              SigOverlay.victory => find.byType(SigVictory),
              SigOverlay.failure ||
              SigOverlay.heartLoss => find.byType(SigFailure),
            };
            if (panel == null) continue;
            final l = SigBoardGame.layoutFor(
              scene,
              box.size.width,
              box.size.height,
            );
            final top = box.localToGlobal(l.assembly.topLeft);
            final bottom = box.localToGlobal(l.assembly.bottomRight);
            final panelTop = tester.getRect(panel).top;
            expect(
              bottom.dy,
              lessThanOrEqualTo(panelTop + 0.5),
              reason: '$o: assembly bottom ${bottom.dy} > panel $panelTop',
            );
            // Still on screen, under the HUD's top edge at most.
            expect(top.dy, greaterThanOrEqualTo(0));
            expect(tester.takeException(), isNull);
          }
          expect(sizes, hasLength(1));
        });
      }
    }
  });

  testWidgets('a tap rotates through the real engine with feedback', (
    tester,
  ) async {
    final log = SigFeedbackLog();
    final screen = SigScreen(
      palette: p,
      scene: scenes.start(1),
      interactive: true,
      feedback: log,
    );
    await _show(tester, screen, standard);
    final before = scenes.start(1).movesLeft;
    expect(find.text('$before'), findsOneWidget);
    await tester.tapAt(_tile(tester, screen, scenes.start(1).tutorialCell!));
    await pumpFrames(tester, total: const Duration(milliseconds: 500));
    expect(find.text('${before - 1}'), findsOneWidget);
    expect(log.played, containsAllInOrder([SigSound.rotate, SigSound.snap]));
  });

  testWidgets('solving plays the full victory sequence with the real '
      'reward', (tester) async {
    final log = SigFeedbackLog();
    final start = scenes.nearly(1);
    final screen = SigScreen(
      palette: p,
      scene: start,
      interactive: true,
      feedback: log,
      coins: 100,
    );
    await _show(tester, screen, standard);
    await tester.tapAt(_tile(tester, screen, start.solutionTaps().last));
    await pumpFrames(tester, total: const Duration(seconds: 5));
    final solved = start.tap(start.solutionTaps().last);
    expect(solved.solved, isTrue);
    final stars = solved.level.stars.starsFor(solved.movesUsed);
    final reward = EconomyConfig.standard.winReward(
      stars: stars,
      previousBest: 0,
    );
    expect(find.text('NEXT LEVEL'), findsOneWidget);
    expect(find.text('+$reward'), findsOneWidget);
    expect(find.text('${100 + reward}'), findsOneWidget);
    expect(
      log.played,
      containsAllInOrder([SigSound.rotate, SigSound.victory, SigSound.star]),
    );
    expect(log.played, contains(SigSound.coin));
    expect(log.played.where((s) => s == SigSound.star), hasLength(stars));
  });

  testWidgets('the last campaign level offers DONE, not NEXT LEVEL', (
    tester,
  ) async {
    await _show(
      tester,
      SigVictory(
        palette: SignaturePalette.light,
        t: 1,
        level: 10000,
        stars: 3,
        movesUsed: 6,
        moveBudget: 10,
        goals: const [],
        reward: 30,
        time: 0,
        onNext: () {},
        isLast: true,
      ),
      standard,
    );
    expect(find.text('LEVEL 10000 COMPLETE'), findsOneWidget);
    expect(find.widgetWithText(SigButton, 'DONE'), findsOneWidget);
    expect(find.text('NEXT LEVEL'), findsNothing);
  });

  for (final t in const [0.15, 0.4, 0.7, 1.0]) {
    testWidgets('NEXT LEVEL never looks disabled (t = $t)', (tester) async {
      var nexts = 0;
      await _show(
        tester,
        SigVictory(
          palette: SignaturePalette.light,
          t: t,
          level: 7,
          stars: 3,
          movesUsed: 6,
          moveBudget: 10,
          goals: const [],
          reward: 30,
          time: 0,
          onNext: () => nexts++,
        ),
        standard,
      );
      final next = find.widgetWithText(SigButton, 'NEXT LEVEL');
      expect(tester.widget<SigButton>(next).onPressed, isNotNull);
      final dimmed = find.ancestor(
        of: next,
        matching: find.byWidgetPredicate((w) => w is Opacity && w.opacity < 1),
      );
      expect(dimmed, findsNothing);
      await tester.tap(next);
      expect(nexts, 1);
    });
  }

  testWidgets('out of moves, then retry consumes exactly one preview '
      'life', (tester) async {
    final log = SigFeedbackLog();
    final start = scenes.lowMoves(20, 1);
    final screen = SigScreen(
      palette: p,
      scene: start,
      interactive: true,
      feedback: log,
      lives: 3,
    );
    await _show(tester, screen, standard);
    final taps = start.solutionTaps();
    final waste = start.board.positions.firstWhere(
      (q) => start.board.tileAt(q).isRotatable && !taps.contains(q),
    );
    await tester.tapAt(_tile(tester, screen, waste));
    await pumpFrames(tester, total: const Duration(seconds: 3));
    expect(find.text('OUT OF MOVES'), findsOneWidget);
    expect(find.textContaining('2 of 5 left'), findsOneWidget);
    expect(find.bySemanticsLabel('3 of 5 lives'), findsOneWidget);
    await tester.tap(find.text('RETRY'));
    await pumpFrames(tester, total: const Duration(seconds: 2));
    expect(find.text('OUT OF MOVES'), findsNothing);
    expect(find.bySemanticsLabel('2 of 5 lives'), findsOneWidget);
    expect(find.text('${start.level.moveBudget}'), findsOneWidget);
    expect(
      log.played,
      containsAllInOrder([SigSound.heartLoss, SigSound.retry]),
    );
  });

  testWidgets('locked tiles refuse a tap without spending a move', (
    tester,
  ) async {
    final level = scenes.lockedLevel;
    final start = scenes.start(level);
    final log = SigFeedbackLog();
    final screen = SigScreen(
      palette: p,
      scene: start,
      interactive: true,
      feedback: log,
    );
    await _show(tester, screen, standard);
    final locked = start.board.positions.firstWhere(
      (q) => start.board.tileAt(q).locked,
    );
    await tester.tapAt(_tile(tester, screen, locked));
    await pumpFrames(tester, total: const Duration(milliseconds: 500));
    expect(find.text('${start.movesLeft}'), findsOneWidget);
    expect(log.played, contains(SigSound.wrong));
  });

  testWidgets('moves emblem labels low, last and zero states', (tester) async {
    for (final (left, label) in const [
      (12, 'MOVES'),
      (3, 'LOW'),
      (1, 'LAST\nMOVE'),
      (0, 'NO\nMOVES'),
    ]) {
      await _show(
        tester,
        Center(
          child: SigMovesEmblem(palette: p, left: left, budget: 12),
        ),
        standard,
      );
      expect(find.text(label), findsOneWidget, reason: '$left');
    }
  });

  testWidgets('booster selection is a visual preview with feedback', (
    tester,
  ) async {
    final log = SigFeedbackLog();
    final start = scenes.start(36);
    final screen = SigScreen(
      palette: p,
      scene: start,
      interactive: true,
      feedback: log,
      tools: SigShowcase.tray(36),
    );
    await _show(tester, screen, standard);
    await tester.tap(find.text('HAMMER'));
    await pumpFrames(tester, total: const Duration(milliseconds: 300));
    expect(find.textContaining('HAMMER · tap a wrong tile'), findsOneWidget);
    expect(log.played, contains(SigSound.booster));
  });

  testWidgets('reduced motion shows the same states without animation', (
    tester,
  ) async {
    final start = scenes.start(1);
    final screen = SigScreen(
      palette: p,
      scene: start,
      interactive: true,
      reducedMotion: true,
      feedback: SigFeedbackLog(),
    );
    await _show(tester, screen, standard);
    final state = tester.state<SigScreenState>(find.byType(SigScreen));
    await tester.tapAt(_tile(tester, screen, start.tutorialCell!));
    await tester.pump();
    expect(state.game.settleIn, 0);
  });
}
