import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/app/theme/app_theme.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/design_lab/signature/sig_board_game.dart';
import 'package:snap_circuit/design_lab/signature/sig_feedback.dart';
import 'package:snap_circuit/design_lab/signature/sig_scenes.dart';
import 'package:snap_circuit/design_lab/signature/sig_screen.dart';
import 'package:snap_circuit/design_lab/signature/sig_showcase.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

/// Scripted real play of the refined Concept D for the Phase 5.4
/// recordings. The host
/// records the screen (`adb shell screenrecord`) after `RECORDING_READY`.
/// Every frame is the running design lab: real levels, the real engine,
/// real pointer taps at a human pace, real-time frames. Nothing is sped up.
///
/// `--dart-define=SCRIPT=showcase|light|dark|results` picks the sequence.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const script = String.fromEnvironment('SCRIPT', defaultValue: 'showcase');
  final feedback = SigFeedbackLive();

  Future<void> hold(WidgetTester tester, int ms) =>
      tester.pump(Duration(milliseconds: ms));

  Future<void> show(WidgetTester tester, Widget child, {bool dark = false}) =>
      tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          debugShowCheckedModeBanner: false,
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          home: Scaffold(body: child),
        ),
      );

  Future<void> tapTile(WidgetTester tester, LabScene s, GridPosition p) async {
    final r = tester.getRect(
      find.byWidgetPredicate((w) => w is GameWidget).first,
    );
    final l = SigBoardGame.layoutFor(s, r.width, r.height);
    await tester.tapAt(r.topLeft + l.tileRect(p).center);
  }

  SignaturePalette pal(bool dark) =>
      dark ? SignaturePalette.darkMode : SignaturePalette.light;

  /// Plays [start] to victory with its stored solution, then lets the
  /// victory sequence run (celebration, stars, coins, NEXT LEVEL).
  Future<void> solve(
    WidgetTester tester,
    LabScene start, {
    required bool dark,
    int pace = 520,
    int coins = 240,
    int lives = 5,
  }) async {
    await show(
      tester,
      SigScreen(
        palette: pal(dark),
        scene: start,
        tools: SigShowcase.tray(start.level.number),
        interactive: true,
        feedback: feedback,
        coins: coins,
        lives: lives,
      ),
      dark: dark,
    );
    await hold(tester, 900);
    var s = start;
    for (final p in start.solutionTaps()) {
      await tapTile(tester, s, p);
      s = s.tap(p);
      await hold(tester, pace);
    }
    await hold(tester, 3300);
  }

  /// Runs out of moves, shows the failure panel, retries (one preview life
  /// cracks), then solves the restarted level.
  Future<void> failAndRetry(
    WidgetTester tester,
    SigScenes scenes,
    int level, {
    required bool dark,
  }) async {
    final start = scenes.lowMoves(level, 1);
    await show(
      tester,
      SigScreen(
        palette: pal(dark),
        scene: start,
        tools: SigShowcase.tray(level),
        interactive: true,
        feedback: feedback,
      ),
      dark: dark,
    );
    await hold(tester, 1000);
    final needed = start.solutionTaps().toSet();
    final waste = start.board.positions.firstWhere(
      (q) => start.board.tileAt(q).isRotatable && !needed.contains(q),
    );
    await tapTile(tester, start, waste);
    await hold(tester, 2600);
    await tester.tap(find.text('RETRY'));
    await hold(tester, 1800);
    var s = LabScene.start(start.level);
    for (final p in s.solutionTaps()) {
      await tapTile(tester, s, p);
      s = s.tap(p);
      await hold(tester, 460);
    }
    await hold(tester, 3000);
  }

  /// Selects a booster (visual preview), shows its caption, then plays a
  /// tile so the activation state shows.
  Future<void> booster(
    WidgetTester tester,
    SigScenes scenes,
    int level, {
    required bool dark,
  }) async {
    final start = scenes.start(level);
    await show(
      tester,
      SigScreen(
        palette: pal(dark),
        scene: start,
        tools: SigShowcase.tray(level),
        interactive: true,
        feedback: feedback,
      ),
      dark: dark,
    );
    await hold(tester, 900);
    for (final name in ['HINT', 'HAMMER']) {
      await tester.tap(find.text(name));
      await hold(tester, 1100);
    }
    await tapTile(tester, start, start.solutionTaps().first);
    await hold(tester, 1300);
  }

  Future<void> screens(
    WidgetTester tester,
    SigShowcase showcase,
    List<String> names, {
    required bool dark,
    int ms = 1700,
  }) async {
    final shots = showcase.shots();
    for (final n in names) {
      final shot = shots.firstWhere((s) => s.name == n);
      await show(tester, shot.build(pal(dark)), dark: dark);
      await hold(tester, ms);
    }
  }

  testWidgets('Concept D refined recording: $script', (tester) async {
    final campaign = await CampaignLoader(rootBundle).load();
    final scenes = SigScenes(campaign);
    final showcase = SigShowcase(scenes);
    final multi = scenes.multiChannelLevel;
    await show(tester, ColoredBox(color: SignaturePalette.light.backgroundTop));
    debugPrint('RECORDING_READY');
    await hold(tester, 4000); // the host starts screenrecord

    switch (script) {
      case 'light':
        await screens(tester, showcase, [
          '24_splash',
          '20_main_menu',
        ], dark: false);
        await solve(tester, scenes.start(1), dark: false, pace: 900);
        await solve(tester, scenes.start(10), dark: false);
        await booster(tester, scenes, 36, dark: false);
        await solve(tester, scenes.start(20), dark: false);
        await failAndRetry(tester, scenes, 20, dark: false);
        await solve(tester, scenes.start(multi), dark: false, pace: 440);
        await screens(tester, showcase, [
          '21_level_map',
          '23_collection',
          '22_settings',
          '25_pause',
        ], dark: false);
      case 'dark':
        await screens(tester, showcase, [
          '24_splash',
          '20_main_menu',
        ], dark: true);
        await solve(tester, scenes.start(1), dark: true, pace: 900);
        await solve(tester, scenes.start(20), dark: true);
        await failAndRetry(tester, scenes, 20, dark: true);
        await booster(tester, scenes, 36, dark: true);
        await solve(tester, scenes.start(multi), dark: true, pace: 440);
        await solve(
          tester,
          scenes.start(scenes.lockedLevel),
          dark: true,
          pace: 420,
        );
        await screens(tester, showcase, [
          '21_level_map',
          '23_collection',
          '26_out_of_lives',
        ], dark: true);
      case 'results': // victory, failure, retry and heart loss, ~40 s
        await solve(tester, scenes.start(5), dark: false, pace: 620);
        await failAndRetry(tester, scenes, 20, dark: true);
        await failAndRetry(tester, scenes, 10, dark: false);
      default: // showcase, 60–90 s
        await screens(
          tester,
          showcase,
          ['20_main_menu'],
          dark: false,
          ms: 2200,
        );
        await solve(tester, scenes.start(1), dark: false, pace: 900);
        await solve(tester, scenes.start(20), dark: false, pace: 480);
        await booster(tester, scenes, 36, dark: false);
        await solve(tester, scenes.start(multi), dark: true, pace: 380);
        await failAndRetry(tester, scenes, 20, dark: true);
        await solve(tester, scenes.start(64), dark: false, pace: 360);
        await screens(
          tester,
          showcase,
          ['21_level_map', '23_collection', '23b_device_detail'],
          dark: true,
          ms: 2200,
        );
    }
    debugPrint('RECORDING_DONE');
    await show(tester, ColoredBox(color: SignaturePalette.light.backgroundTop));
    await hold(tester, 2500);
    await feedback.dispose();
    await hold(tester, 500);
  });
}
