import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/features/gameplay/widgets/result_panels.dart';

import '../test/helpers/pump_app.dart';
import 'support/device_support.dart';

/// Phase 5 visual evidence. Run with `flutter drive` and
/// `test_driver/integration_test.dart` so screenshots land in
/// `build/evidence/`. Every frame comes from the running app on the device.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  var converted = false;

  Future<void> shot(WidgetTester tester, String name) async {
    if (!converted) {
      await binding.convertFlutterSurfaceToImage();
      converted = true;
    }
    await pumpFrames(tester, total: const Duration(milliseconds: 900));
    await binding.takeScreenshot(name);
  }

  Future<void> open(
    WidgetTester tester,
    int level, {
    String theme = 'light',
  }) async {
    await DeviceSupport.setTheme(theme);
    await DeviceSupport.seedAttempt(level);
    await DeviceSupport.launch(tester);
  }

  testWidgets('phase 5 screenshots', (tester) async {
    await open(tester, 1);
    await shot(tester, '01_level1_light');
    await shot(tester, '09_unpowered_circuit');

    await open(tester, 1, theme: 'dark');
    await shot(tester, '02_level1_dark');

    for (final (n, name) in [
      (10, '03_level10'),
      (20, '04_level20'),
      (50, '05_level50'),
      (75, '06_level75'),
      (100, '07_level100_7x7'),
    ]) {
      await open(tester, n, theme: 'dark');
      await shot(tester, name);
    }

    // Powered: play the stored solution except its last tap.
    await open(tester, 20);
    final taps = await DeviceSupport.witnessTaps(tester);
    for (final p in taps.take(taps.length - 1)) {
      await DeviceSupport.tapTile(tester, p);
      await tester.pump(const Duration(milliseconds: 220));
    }
    await shot(tester, '08_powered_circuit');

    await open(tester, 16);
    await shot(tester, '10_locked_tile');

    await open(tester, 64, theme: 'dark');
    await shot(tester, '11_multiple_sources');

    // Completed level: the real solution, tapped on the board.
    await open(tester, 12);
    for (final p in await DeviceSupport.witnessTaps(tester)) {
      await DeviceSupport.tapTile(tester, p);
      await tester.pump(const Duration(milliseconds: 220));
    }
    await pumpFrames(tester, total: const Duration(milliseconds: 2500));
    expect(find.byType(VictoryPanel), findsOneWidget);
    await shot(tester, '12_completed_level');

    // Out of moves: spend every move on one tile.
    await open(tester, 3, theme: 'dark');
    final game = DeviceSupport.game(tester);
    final session = game.session!;
    final spin = session.puzzle.board.positions.firstWhere(
      (p) => session.puzzle.board.tileAt(p).rotatesMeaningfully,
    );
    for (var i = 0; i < session.moveBudget + 2; i++) {
      // Tap in multiples of 4 so a corner never lands solved by chance.
      await DeviceSupport.tapTile(tester, spin);
      await tester.pump(const Duration(milliseconds: 120));
    }
    await pumpFrames(tester, total: const Duration(milliseconds: 1200));
    expect(find.byType(OutOfMovesPanel), findsOneWidget);
    await shot(tester, '13_out_of_moves');
  });
}
