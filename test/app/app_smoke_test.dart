import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/core/constants/app_constants.dart';
import 'package:snap_circuit/features/dev_smoke/smoke_test_screen.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';
import 'package:snap_circuit/game/engine/smoke_test_game.dart';

import '../helpers/fake_settings_storage.dart';
import '../helpers/pump_app.dart';

Brightness _brightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(SmokeTestScreen))).brightness;

void main() {
  group('App smoke test', () {
    testWidgets('initialises and renders title, tagline and Flame surface', (
      tester,
    ) async {
      await pumpSnapCircuitApp(tester, storage: FakeSettingsStorage());

      expect(find.text(AppConstants.displayName), findsOneWidget);
      expect(find.text(AppConstants.tagline), findsOneWidget);
      expect(find.byType(GameWidget<SmokeTestGame>), findsOneWidget);
      expect(find.text('Flame taps: 0'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('theme toggle switches Light -> Dark -> Light and persists', (
      tester,
    ) async {
      final storage = FakeSettingsStorage({
        ThemeModeController.storageKey: 'light',
      });
      await pumpSnapCircuitApp(tester, storage: storage);
      expect(_brightness(tester), Brightness.light);

      await tester.tap(find.byKey(SmokeTestScreen.themeToggleKey));
      await pumpFrames(tester);
      expect(_brightness(tester), Brightness.dark);
      expect(storage.values[ThemeModeController.storageKey], 'dark');

      await tester.tap(find.byKey(SmokeTestScreen.themeToggleKey));
      await pumpFrames(tester);
      expect(_brightness(tester), Brightness.light);
      expect(storage.values[ThemeModeController.storageKey], 'light');
    });

    testWidgets('starts in Dark Mode when dark was saved', (tester) async {
      await pumpSnapCircuitApp(
        tester,
        storage: FakeSettingsStorage({ThemeModeController.storageKey: 'dark'}),
      );

      expect(_brightness(tester), Brightness.dark);
    });

    testWidgets('a real pointer tap on the game surface reaches Flame', (
      tester,
    ) async {
      await pumpSnapCircuitApp(tester, storage: FakeSettingsStorage());

      final gameCenter = tester.getCenter(
        find.byKey(SmokeTestScreen.gameViewKey),
      );
      await tester.tapAt(gameCenter);
      await pumpFrames(tester);

      expect(find.text('Flame taps: 1'), findsOneWidget);
    });

    testWidgets('a tap outside the probe tile is ignored', (tester) async {
      await pumpSnapCircuitApp(tester, storage: FakeSettingsStorage());

      final topLeft = tester.getTopLeft(
        find.byKey(SmokeTestScreen.gameViewKey),
      );
      await tester.tapAt(topLeft + const Offset(4, 4));
      await pumpFrames(tester);

      expect(find.text('Flame taps: 0'), findsOneWidget);
    });
  });
}
