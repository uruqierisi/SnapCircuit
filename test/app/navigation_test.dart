import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/shell/hub_tab.dart';
import 'package:snap_circuit/core/constants/app_constants.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_screen.dart';
import 'package:snap_circuit/features/menu/sig_home_hub.dart';
import 'package:snap_circuit/features/progression/sig_level_sheet.dart';
import 'package:snap_circuit/features/progression/sig_progress_screens.dart';
import 'package:snap_circuit/features/settings/sig_settings_screen.dart';
import 'package:snap_circuit/shared/signature/sig_hub_bar.dart';

import '../game/board/board_fixtures.dart';
import '../helpers/fake_settings_storage.dart';
import '../helpers/pump_app.dart';
import '../helpers/real_fonts.dart';
import '../helpers/sig_app.dart';

Future<void> _open(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(label));
  await pumpFrames(tester, total: const Duration(seconds: 1));
}

void main() {
  setUpAll(loadRealFonts);

  testWidgets('LEVELS shows real progress; levels open through a preview', (
    tester,
  ) async {
    await bootToMenu(
      tester,
      saves: seededSaves(3, bestStars: {level(1).id: 3, level(2).id: 2}),
    );
    await _open(tester, 'LEVELS tab');
    expect(find.byType(SigMapScreen), findsOneWidget);
    expect(find.byType(SigHubBar), findsOneWidget, reason: 'bar stays');
    expect(find.bySemanticsLabel('5 stars earned'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('^Level 1, completed, 3 stars')),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('^Level 3, play')), findsOneWidget);

    // A locked level explains itself and never opens.
    final locked = find.bySemanticsLabel(RegExp('^Level 4, locked'));
    expect(locked, findsOneWidget);
    await tester.tap(locked, warnIfMissed: false);
    await pumpFrames(tester);
    expect(
      find.text('Level 4 is locked. Complete level 3 to go on.'),
      findsOneWidget,
    );
    expect(find.byType(SigLevelSheet), findsNothing);
    expect(find.byType(SigGameplayScreen), findsNothing, reason: 'locked');
    expect(player(tester).active, isNull);

    // A completed level previews its real facts, then replays.
    await tester.tap(find.bySemanticsLabel(RegExp('^Level 2, completed')));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.byType(SigLevelSheet), findsOneWidget);
    expect(find.bySemanticsLabel('Best 2 of 3 stars'), findsOneWidget);
    expect(
      find.bySemanticsLabel('MOVES ${level(2).moveBudget}'),
      findsOneWidget,
    );
    expect(player(tester).active, isNull, reason: 'preview starts nothing');
    await tester.tap(find.text('PLAY LEVEL 2'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.byType(SigGameplayScreen), findsOneWidget);
    expect(active(tester).levelId, level(2).id, reason: 'replay is allowed');
  });

  testWidgets('a saved attempt elsewhere is continued first, and said so', (
    tester,
  ) async {
    await bootToMenu(tester, saves: seededSaves(3, active: sessionFor(1)));
    await _open(tester, 'LEVELS tab');
    await tester.tap(find.bySemanticsLabel(RegExp('^Level 3, play')));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(
      find.text('LEVEL 1 IS IN PROGRESS · FINISH IT FIRST'),
      findsOneWidget,
    );
    await tester.tap(find.text('CONTINUE LEVEL 1 FIRST'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(active(tester).levelId, level(1).id);
  });

  testWidgets('DEVICES shows locked and unlocked devices honestly', (
    tester,
  ) async {
    await bootToMenu(
      tester,
      saves: seededSaves(
        11,
        bestStars: {for (var n = 1; n <= 10; n++) level(n).id: 1},
      ),
    );
    // The collected lamp is new to the album (Phase 17): the tab says so.
    await _open(tester, 'DEVICES tab, 1 NEW');
    expect(find.byType(SigCollectionScreen), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r', unlocked, new$')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'unlocks at lv \d+$')), findsWidgets);
    expect(
      tester.getSemantics(find.bySemanticsLabel('DEVICES tab, 1 NEW')),
      isSemantics(isSelected: true, isButton: true, hasTapAction: true),
    );
  });

  testWidgets('system back on a tab returns Home; the hub stays', (
    tester,
  ) async {
    await bootToMenu(tester);
    await _open(tester, 'LEVELS tab');
    expect(find.byType(SigMapScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.byType(SigMapScreen), findsNothing);
    expect(find.byType(SigHomeHub), findsOneWidget);
  });

  testWidgets('the tab survives a level: leaving play returns to Levels', (
    tester,
  ) async {
    await bootToMenu(tester);
    await _open(tester, 'LEVELS tab');
    await tester.tap(find.bySemanticsLabel(RegExp('^Level 1, play')));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    await tester.tap(find.text('PLAY LEVEL 1'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.byType(SigGameplayScreen), findsOneWidget);
    await tester.binding.handlePopRoute(); // pause
    await pumpFrames(tester);
    expect(container(tester).read(hubTabProvider), SigHubTab.levels);
  });

  testWidgets('settings persist sound, haptics, motion and theme', (
    tester,
  ) async {
    final storage = FakeSettingsStorage();
    await bootToMenu(tester, storage: storage);
    await tester.tap(find.bySemanticsLabel('Settings'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.byType(SigSettingsScreen), findsOneWidget);
    expect(find.text(AppConstants.attribution), findsOneWidget);
    expect(find.text(AppConstants.developerUrl), findsOneWidget);
    // Back is its own control, never merged with the title.
    expect(
      tester.getSemantics(find.bySemanticsLabel('Back')),
      matchesSemantics(label: 'Back', isButton: true, hasTapAction: true),
    );

    await tester.tap(find.bySemanticsLabel('Sound effects'));
    await tester.tap(find.bySemanticsLabel('Haptics'));
    await tester.tap(find.bySemanticsLabel('Reduce motion'));
    await tester.tap(find.bySemanticsLabel('DARK theme'));
    await pumpFrames(tester);
    expect(storage.values['settings.sound'], 'false');
    expect(storage.values['settings.haptics'], 'false');
    expect(storage.values['settings.reduced_motion'], 'true');
    expect(storage.values['settings.theme_mode'], 'dark');
    final context = tester.element(find.byType(SigSettingsScreen));
    expect(Theme.of(context).brightness, Brightness.dark);

    // A relaunch reads every choice back.
    await tester.pumpWidget(const SizedBox.shrink());
    await bootToMenu(tester, storage: storage);
    await tester.tap(find.bySemanticsLabel('Settings'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    for (final label in ['Sound effects', 'Haptics']) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        matchesSemantics(
          label: label,
          isButton: true,
          hasToggledState: true,
          hasTapAction: true,
        ),
      );
    }
    expect(
      tester.getSemantics(find.bySemanticsLabel('Reduce motion')),
      matchesSemantics(
        label: 'Reduce motion',
        isButton: true,
        hasToggledState: true,
        isToggled: true,
        hasTapAction: true,
      ),
    );
    await tester.tap(find.bySemanticsLabel('SYSTEM theme'));
    await pumpFrames(tester);
    expect(storage.values['settings.theme_mode'], 'system');
  });

  testWidgets('the gameplay back button pauses instead of leaving', (
    tester,
  ) async {
    await bootToGame(tester);
    final attempt = active(tester).attemptId;
    final handled = await tester.binding.handlePopRoute();
    expect(handled, isTrue);
    await pumpFrames(tester);
    expect(find.text('PAUSED'), findsOneWidget);
    expect(active(tester).attemptId, attempt);
    await tester.binding.handlePopRoute();
    await pumpFrames(tester);
    expect(find.text('PAUSED'), findsNothing);
    expect(find.byType(SigGameplayScreen), findsOneWidget);
  });
}
