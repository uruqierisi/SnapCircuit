import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/features/gameplay/widgets/result_panels.dart';

import '../test/helpers/pump_app.dart';
import 'support/device_support.dart';

/// Phase 5.1 visual evidence (`build/evidence/phase5_1/`). Run with
/// `flutter drive --driver=test_driver/integration_test.dart`. Every frame
/// comes from the running app on the device.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  var converted = false;

  Future<void> shot(
    WidgetTester tester,
    String name, {
    Duration settle = const Duration(milliseconds: 900),
  }) async {
    if (!converted) {
      await binding.convertFlutterSurfaceToImage();
      converted = true;
    }
    await pumpFrames(tester, total: settle);
    await binding.takeScreenshot('phase5_1/$name');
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

  /// Plays the stored solution, leaving out the last [spare] taps.
  Future<void> play(WidgetTester tester, {int spare = 0}) async {
    final taps = await DeviceSupport.witnessTaps(tester);
    for (final p in taps.take(taps.length - spare)) {
      await DeviceSupport.tapTile(tester, p);
      await tester.pump(const Duration(milliseconds: 240));
    }
  }

  testWidgets('phase 5.1 screenshots', (tester) async {
    await open(tester, 1);
    await shot(tester, '01_l1_light_tutorial');
    await open(tester, 1, theme: 'dark');
    await shot(tester, '02_l1_dark');
    await open(tester, 10);
    await shot(tester, '03_l10_light');
    await open(tester, 10, theme: 'dark');
    await shot(tester, '04_l10_dark');
    await open(tester, 16);
    await shot(tester, '05_l16_light');
    await open(tester, 20);
    await play(tester, spare: 1);
    await shot(tester, '06_l20_powered');
    await open(tester, 50);
    await shot(tester, '07_l50_light');
    await open(tester, 50, theme: 'dark');
    await shot(tester, '08_l50_dark');
    await open(tester, 75);
    await shot(tester, '09_l75');
    await open(tester, 100);
    await shot(tester, '10_l100_light');
    await open(tester, 100, theme: 'dark');
    await shot(tester, '11_l100_dark');

    // Locked tiles, with the refusal shake caught mid-way.
    await open(tester, 16, theme: 'dark');
    final s16 = DeviceSupport.game(tester).session!;
    final locked = s16.puzzle.board.positions.firstWhere(
      (p) => s16.puzzle.board.tileAt(p).locked,
    );
    await DeviceSupport.tapTile(tester, locked);
    await shot(
      tester,
      '12_locked_tiles',
      settle: const Duration(milliseconds: 80),
    );

    await open(tester, 64, theme: 'dark');
    await play(tester, spare: 2);
    await shot(tester, '13_multiple_channels');

    await open(tester, 41);
    await play(tester, spare: 1);
    await shot(tester, '14_active_devices');

    // Victory: the real solution; then the card with stars and coins.
    await open(tester, 12, theme: 'dark');
    await play(tester);
    await shot(
      tester,
      '15a_victory_celebration',
      settle: const Duration(milliseconds: 500),
    );
    await pumpFrames(tester, total: const Duration(milliseconds: 2600));
    expect(find.byType(VictoryPanel), findsOneWidget);
    await shot(tester, '15_victory');

    // Failure: spend every move on a tile the solution never turns.
    await open(tester, 3);
    final s3 = DeviceSupport.game(tester).session!;
    final needed = (await DeviceSupport.witnessTaps(tester)).toSet();
    final spin = s3.puzzle.board.positions.firstWhere(
      (p) =>
          s3.puzzle.board.tileAt(p).rotatesMeaningfully && !needed.contains(p),
    );
    for (var i = 0; i < s3.moveBudget; i++) {
      await DeviceSupport.tapTile(tester, spin);
      await tester.pump(const Duration(milliseconds: 120));
    }
    await pumpFrames(tester, total: const Duration(milliseconds: 1200));
    expect(find.byType(OutOfMovesPanel), findsOneWidget);
    await shot(tester, '16_failure');

    await tester.tap(find.byKey(OutOfMovesPanel.retryKey));
    await shot(
      tester,
      '17_heart_loss',
      settle: const Duration(milliseconds: 260),
    );

    await open(tester, 2, theme: 'dark');
    await shot(tester, '18_tutorial_dark');
  });
}
