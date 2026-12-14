import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/core/constants/app_constants.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_screen.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/features/progression/sig_progress_screens.dart';
import 'package:snap_circuit/features/settings/sig_settings_screen.dart';
import 'package:snap_circuit/shared/signature/sig_failure.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';

import 'support/prod_support.dart';

/// Phase 5.5 end-to-end journey on a device: the production app (not the
/// design lab) on an isolated profile, through every main screen, a win,
/// a failure, relaunches and settings. Screens go to
/// `build/evidence/phase5_5/journey/`. Pacing leaves each step on screen
/// long enough to read in a screen recording.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const beat = Duration(milliseconds: 900);
  var converted = false;

  Future<void> shot(WidgetTester tester, String name) async {
    if (!converted) {
      await binding.convertFlutterSurfaceToImage();
      converted = true;
    }
    await tester.pump();
    await binding.takeScreenshot('phase5_5/journey/$name');
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await run(tester, beat);
  }

  Future<void> tapLabel(WidgetTester tester, Pattern label) async {
    await tester.tap(find.bySemanticsLabel(label).first);
    await run(tester, beat);
  }

  testWidgets('production journey with persistence', (tester) async {
    final profile = await ProdProfile.fresh('journey');
    addTearDown(profile.dispose);
    final campaign = profile.campaign;
    debugPrint('JOURNEY START');
    // Time for a screen recorder to attach (see the Phase 5.5 report).
    await Future<void>.delayed(const Duration(seconds: 4));

    // 01 Splash, 02 main menu.
    await profile.launch(tester);
    // The intro carries the attribution; Home never does (D-060, D-062).
    // It shows for only part of the 1.8 s intro, and debug frames on an
    // emulator are slow, so wait for it rather than assume the timing.
    await until(
      tester,
      find.text(AppConstants.attribution),
      limit: const Duration(milliseconds: 1500),
    );
    expect(find.text(AppConstants.attribution), findsOneWidget);
    await shot(tester, '00_studio_intro');
    await run(tester, const Duration(milliseconds: 1100));
    await shot(tester, '01_splash');
    await until(tester, find.byType(SigHomeScreen));
    await run(tester, beat);
    expect(find.textContaining('PLAY  ·  LEVEL 1'), findsOneWidget);
    await shot(tester, '02_menu');
    expect(find.text(AppConstants.attribution), findsNothing);
    final startCoins = playerOf(tester).wallet.balance;
    final startLives = playerOf(tester).lives.count;

    // 03 PLAY opens level 1.
    await tester.tap(find.textContaining('PLAY  ·  LEVEL 1'));
    await run(tester, beat);
    expect(find.byType(SigGameplayScreen), findsOneWidget);
    await shot(tester, '03_level1');

    // 04 Win level 1: reward and unlock, exactly once.
    final l1 = playerOf(tester).active!;
    for (final p in solutionTaps(campaign, l1)) {
      await tapCell(tester, p);
      await run(tester, const Duration(milliseconds: 350));
    }
    await until(tester, find.byType(SigVictory));
    await run(tester, const Duration(seconds: 3));
    final reward = tester.widget<SigVictory>(find.byType(SigVictory)).reward;
    expect(reward, greaterThan(0));
    expect(playerOf(tester).wallet.balance, startCoins + reward);
    expect(playerOf(tester).progress.unlockedLevel, 2);
    await shot(tester, '04_victory');

    // 05 NEXT opens level 2.
    await tapText(tester, 'NEXT LEVEL');
    expect(playerOf(tester).active!.levelId, campaign.byNumber(2)!.id);
    await shot(tester, '05_level2');

    // 06 Pause, 07 menu (no move yet: leaving is free).
    await tapLabel(tester, 'Pause');
    expect(find.text('Restarting or leaving now is free'), findsOneWidget);
    await shot(tester, '06_pause');
    await tapText(tester, 'MENU');
    expect(find.byType(SigHomeScreen), findsOneWidget);
    expect(playerOf(tester).lives.count, startLives);
    expect(find.textContaining('PLAY  ·  LEVEL 2'), findsOneWidget);
    await shot(tester, '07_menu_after_win');

    // 08 Map with real progress, 09 devices.
    await tapLabel(tester, 'LEVELS tab');
    expect(find.byType(SigMapScreen), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('^Level 1, completed')),
      findsOneWidget,
    );
    await shot(tester, '08_map');
    await tapLabel(tester, 'DEVICES tab');
    expect(find.byType(SigCollectionScreen), findsOneWidget);
    await shot(tester, '09_devices');
    await tapLabel(tester, 'HOME tab');

    // 10 Settings: dark theme.
    await tapLabel(tester, 'Settings');
    expect(find.byType(SigSettingsScreen), findsOneWidget);
    await tapLabel(tester, 'DARK theme');
    await shot(tester, '10_settings_dark');
    await tapLabel(tester, 'Back');
    await shot(tester, '11_menu_dark');

    // 12 Relaunch: progress, coins and theme persist.
    final coins = playerOf(tester).wallet.balance;
    await tester.pumpWidget(const SizedBox.shrink());
    await run(tester, beat);
    await profile.launch(tester);
    await until(tester, find.byType(SigHomeScreen));
    await run(tester, beat);
    expect(playerOf(tester).wallet.balance, coins);
    expect(playerOf(tester).progress.unlockedLevel, 2);
    final menuContext = tester.element(find.byType(SigHomeScreen));
    expect(Theme.of(menuContext).brightness, Brightness.dark);
    await shot(tester, '12_relaunch_menu_dark');

    // 13 Level 2, 14 out of moves (no life lost yet).
    await tester.tap(find.textContaining('PLAY  ·  LEVEL 2'));
    await run(tester, beat);
    await shot(tester, '13_level2_dark');
    final l2 = playerOf(tester).active!;
    final idle = idleCell(campaign, l2);
    final lives = playerOf(tester).lives.count;
    for (var i = 0; i < l2.moveBudget; i++) {
      await tapCell(tester, idle);
      await run(tester, const Duration(milliseconds: 250));
    }
    await until(tester, find.byType(SigFailure));
    await run(tester, beat);
    expect(playerOf(tester).lives.count, lives);
    await shot(tester, '14_out_of_moves_dark');

    // 15 Retry costs exactly one life.
    await tester.tap(find.text('RETRY'));
    await run(tester, const Duration(milliseconds: 300));
    await shot(tester, '15_heart_loss_dark');
    await run(tester, const Duration(seconds: 2));
    expect(playerOf(tester).lives.count, lives - 1);
    final retry = playerOf(tester).active!;
    expect(retry.attemptId, isNot(l2.attemptId));
    expect(retry.movesUsed, 0);

    // 16 A move, then a relaunch mid-attempt: the attempt resumes.
    await tapCell(tester, idle);
    await run(tester, beat);
    await tester.pumpWidget(const SizedBox.shrink());
    await profile.launch(tester);
    await until(tester, find.byType(SigHomeScreen));
    await run(tester, beat);
    await tester.tap(find.textContaining('PLAY  ·  LEVEL 2'));
    await run(tester, beat);
    final resumed = playerOf(tester).active!;
    expect(resumed.attemptId, retry.attemptId);
    expect(resumed.movesUsed, 1);
    expect(playerOf(tester).lives.count, lives - 1);
    await shot(tester, '16_resumed_attempt_dark');

    // 17 Restart after a move costs one life, once.
    await tapLabel(tester, 'Pause');
    expect(find.text('Restarting or leaving now uses 1 life'), findsOneWidget);
    await tapText(tester, 'RESTART');
    await run(tester, beat);
    expect(playerOf(tester).lives.count, lives - 2);
    expect(playerOf(tester).active!.movesUsed, 0);
    await shot(tester, '17_restarted_dark');

    // 18 Back to light, relaunch: theme and lives persist.
    await tapLabel(tester, 'Pause');
    await tapText(tester, 'MENU');
    await tapLabel(tester, 'Settings');
    await tapLabel(tester, 'LIGHT theme');
    await tapLabel(tester, 'Back');
    await tester.pumpWidget(const SizedBox.shrink());
    await profile.launch(tester);
    await until(tester, find.byType(SigHomeScreen));
    await run(tester, beat);
    expect(
      Theme.of(tester.element(find.byType(SigHomeScreen))).brightness,
      Brightness.light,
    );
    expect(playerOf(tester).lives.count, lives - 2);
    expect(playerOf(tester).progress.unlockedLevel, 2);
    await shot(tester, '18_relaunch_light');
    await tester.pumpWidget(const SizedBox.shrink());
    await profile.dispose();
    await run(tester, const Duration(milliseconds: 300));
  });
}
