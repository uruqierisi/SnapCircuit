import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snap_circuit/core/constants/app_constants.dart';
import 'package:snap_circuit/features/dev_smoke/smoke_test_screen.dart';
import 'package:snap_circuit/game/engine/smoke_test_game.dart';
import 'package:snap_circuit/main.dart' as app;

import '../test/helpers/pump_app.dart';

/// On-device Phase 0 check: real startup path (main), real plugins
/// (SharedPreferences), real Flame rendering and input.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('app boots on device, renders Flame, handles input and theme', (
    tester,
  ) async {
    // Start from a clean settings store.
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    await app.main();
    await pumpFrames(tester);

    expect(find.text(AppConstants.displayName), findsOneWidget);
    expect(find.byType(GameWidget<SmokeTestGame>), findsOneWidget);
    expect(find.text('Flame taps: 0'), findsOneWidget);

    await tester.tapAt(
      tester.getCenter(find.byKey(SmokeTestScreen.gameViewKey)),
    );
    await pumpFrames(tester);
    expect(find.text('Flame taps: 1'), findsOneWidget);

    Brightness brightness() =>
        Theme.of(tester.element(find.byType(SmokeTestScreen))).brightness;
    final before = brightness();

    await tester.tap(find.byKey(SmokeTestScreen.themeToggleKey));
    await pumpFrames(tester);
    expect(brightness(), isNot(before));
    expect(prefs.getString('settings.theme_mode'), isNotNull);

    expect(tester.takeException(), isNull);
  });
}
