import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/gameplay/gameplay_screen.dart';
import 'package:snap_circuit/features/gameplay/widgets/gameplay_hud.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';
import 'package:snap_circuit/game/board/circuit_board_game.dart';

import '../helpers/fake_settings_storage.dart';
import '../helpers/pump_app.dart';

Brightness _brightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(GameplayScreen))).brightness;

void main() {
  group('App smoke test', () {
    testWidgets('boots into level 1 with the HUD and the Flame board', (
      tester,
    ) async {
      await pumpSnapCircuitApp(tester, storage: FakeSettingsStorage());

      expect(find.text('LEVEL'), findsOneWidget);
      expect(find.text('MOVES LEFT'), findsOneWidget);
      expect(find.text('POWER DEVICES'), findsOneWidget);
      expect(find.byType(GameWidget<CircuitBoardGame>), findsOneWidget);
      expect(find.bySemanticsLabel('Level 1'), findsOneWidget);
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

      await tester.tap(find.byKey(GameplayHud.themeKey));
      await pumpFrames(tester);
      expect(_brightness(tester), Brightness.dark);
      expect(storage.values[ThemeModeController.storageKey], 'dark');

      await tester.tap(find.byKey(GameplayHud.themeKey));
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
  });
}
