import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/features/gameplay/widgets/gameplay_hud.dart';
import 'package:snap_circuit/features/gameplay/widgets/result_panels.dart';

import 'support/device_support.dart';

/// Scripted real play for the gameplay recording (Phase 5.1). The host
/// records the emulator screen (`adb shell screenrecord`) once
/// `RECORDING_READY` is printed. Every frame is the running app; taps are
/// real pointer events at a human pace.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  Future<void> hold(WidgetTester tester, int ms) =>
      tester.pump(Duration(milliseconds: ms));

  /// Plays the stored solution, then waits through the victory sequence
  /// (celebration, stars, coin flight).
  Future<void> solve(WidgetTester tester, {int pace = 520}) async {
    for (final p in await DeviceSupport.witnessTaps(tester)) {
      await DeviceSupport.tapTile(tester, p);
      await hold(tester, pace);
    }
    for (var w = 0; w < 80; w++) {
      await hold(tester, 50);
      if (find.byKey(VictoryPanel.nextKey).evaluate().isNotEmpty) break;
    }
    await hold(tester, 2800);
  }

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.byKey(VictoryPanel.nextKey));
    await hold(tester, 1500);
  }

  testWidgets('gameplay recording', (tester) async {
    await DeviceSupport.setTheme('light');
    await DeviceSupport.seedAttempt(1);
    await DeviceSupport.launch(tester);
    debugPrint('RECORDING_READY');
    await hold(tester, 5000); // the host starts screenrecord

    // Contextual tutorial, rotation, victory, coins, level transition.
    await hold(tester, 1500);
    await solve(tester, pace: 700);
    await next(tester);
    await hold(tester, 1200);
    await solve(tester);
    await next(tester);

    // Level 3: run out of moves, then retry (one life, shown in the HUD).
    final s3 = DeviceSupport.game(tester).session!;
    final needed = (await DeviceSupport.witnessTaps(tester)).toSet();
    final spin = s3.puzzle.board.positions.firstWhere(
      (p) =>
          s3.puzzle.board.tileAt(p).rotatesMeaningfully && !needed.contains(p),
    );
    for (var i = 0; i < s3.moveBudget; i++) {
      await DeviceSupport.tapTile(tester, spin);
      await hold(tester, 330);
    }
    await hold(tester, 2200);
    await tester.tap(find.byKey(OutOfMovesPanel.retryKey));
    await hold(tester, 2200);
    await solve(tester);
    await next(tester);

    // Switch to Dark Mode from the HUD and keep playing.
    await tester.tap(find.byKey(GameplayHud.themeKey));
    await hold(tester, 1200);
    await solve(tester);
    await next(tester);
    await solve(tester, pace: 600);

    // Advanced: multi-channel 6×6 with locked tiles.
    await DeviceSupport.seedAttempt(64);
    await DeviceSupport.launch(tester);
    final locked = DeviceSupport.game(tester).tiles.entries
        .firstWhere((e) => e.value.tile.locked)
        .key;
    await DeviceSupport.tapTile(tester, locked);
    await hold(tester, 900);
    await solve(tester, pace: 420);
    expect(find.byKey(VictoryPanel.nextKey), findsOneWidget);
    await next(tester);
    debugPrint('RECORDING_DONE');
    await hold(tester, 2500);
  });
}
