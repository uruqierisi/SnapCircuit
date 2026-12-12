import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snap_circuit/features/gameplay/gameplay_screen.dart';
import 'package:snap_circuit/features/gameplay/widgets/gameplay_hud.dart';

import '../test/helpers/pump_app.dart';
import 'support/device_support.dart';

/// On-device check of the real startup path: main(), plugins, the save
/// file, the bundled campaign and the Flame board with real input.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('first launch opens level 1; a tap rotates and costs a move', (
    tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await DeviceSupport.clearSave();

    await DeviceSupport.launch(tester);

    expect(find.bySemanticsLabel('Level 1'), findsOneWidget);
    expect(DeviceSupport.gameFinder, findsOneWidget);
    final game = DeviceSupport.game(tester);
    final before = game.session!;
    final cell = before.puzzle.board.positions.firstWhere(
      (p) => before.puzzle.board.tileAt(p).rotatesMeaningfully,
    );

    await DeviceSupport.tapTile(tester, cell);
    await pumpFrames(tester);

    final after = game.session!;
    expect(after.movesUsed, before.movesUsed + 1);
    expect(
      after.puzzle.board.tileAt(cell),
      before.puzzle.board.tileAt(cell).rotatedClockwise(),
    );
    expect(game.tiles[cell]!.visualAngle, game.tiles[cell]!.targetAngle);

    Brightness brightness() =>
        Theme.of(tester.element(find.byType(GameplayScreen))).brightness;
    final theme = brightness();
    await tester.tap(find.byKey(GameplayHud.themeKey));
    await pumpFrames(tester);
    expect(brightness(), isNot(theme));
    expect(prefs.getString('settings.theme_mode'), isNotNull);

    expect(tester.takeException(), isNull);
  });
}
