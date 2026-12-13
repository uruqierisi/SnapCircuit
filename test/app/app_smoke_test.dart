import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/core/constants/app_constants.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_screen.dart';
import 'package:snap_circuit/features/menu/sig_home_hub.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/features/menu/sig_menus.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';

import '../helpers/fake_settings_storage.dart';
import '../helpers/pump_app.dart';
import '../helpers/real_fonts.dart';
import '../helpers/sig_app.dart';

Brightness _brightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(SigHomeScreen))).brightness;

void main() {
  setUpAll(loadRealFonts);

  group('App smoke test', () {
    testWidgets('opens on the splash with the attribution, then the menu', (
      tester,
    ) async {
      await pumpSnapCircuitApp(tester, storage: FakeSettingsStorage());
      expect(find.byType(SigSplash), findsOneWidget);
      expect(find.text(AppConstants.attribution), findsOneWidget);
      expect(find.byType(SigHomeScreen), findsNothing, reason: 'brand beat');

      await pumpFrames(tester, total: const Duration(milliseconds: 2600));
      expect(find.byType(SigHomeScreen), findsOneWidget);
      expect(find.byType(SigHomeHub), findsOneWidget);
      expect(find.text(AppConstants.attribution), findsOneWidget);
      expect(find.textContaining('PLAY  ·  LEVEL 1'), findsOneWidget);
      expect(find.bySemanticsLabel('5 lives, full'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the menu shows the saved coins and opens the saved level', (
      tester,
    ) async {
      await bootToMenu(tester, saves: seededSaves(7));
      final coins = player(tester).wallet.balance;
      expect(find.bySemanticsLabel('$coins coins'), findsOneWidget);
      expect(find.textContaining('PLAY  ·  LEVEL 7'), findsOneWidget);
      await tapPlay(tester);
      expect(find.byType(SigGameplayScreen), findsOneWidget);
      expect(active(tester).levelId, bundledCampaign().byNumber(7)!.id);
    });

    testWidgets('starts in Dark Mode when dark was saved', (tester) async {
      await bootToMenu(
        tester,
        storage: FakeSettingsStorage({ThemeModeController.storageKey: 'dark'}),
      );
      expect(_brightness(tester), Brightness.dark);
    });

    testWidgets('production never shows design-lab chrome', (tester) async {
      await bootToGame(tester);
      for (final text in ['DESIGN PREVIEW', 'CONCEPT', 'SAMPLE', 'PREVIEW']) {
        expect(find.textContaining(text), findsNothing, reason: text);
      }
      expect(
        find.text(AppConstants.attribution),
        findsNothing,
        reason: 'never over gameplay',
      );
    });
  });
}
