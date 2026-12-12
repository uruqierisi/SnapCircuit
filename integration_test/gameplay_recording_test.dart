import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/features/gameplay/widgets/result_panels.dart';

import 'support/device_support.dart';

/// Scripted real play for the Phase 5 gameplay recording. The host records
/// the emulator screen (`adb shell screenrecord`) once `RECORDING_READY` is
/// printed. Every frame is the running app; taps are real pointer events at
/// a human pace.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  Future<void> hold(WidgetTester tester, int ms) =>
      tester.pump(Duration(milliseconds: ms));

  Future<void> solve(WidgetTester tester, {int pace = 480}) async {
    for (final p in await DeviceSupport.witnessTaps(tester)) {
      await DeviceSupport.tapTile(tester, p);
      await hold(tester, pace);
    }
    for (var w = 0; w < 80; w++) {
      await hold(tester, 50);
      if (find.byKey(VictoryPanel.nextKey).evaluate().isNotEmpty) break;
    }
    await hold(tester, 1600);
  }

  testWidgets('gameplay recording', (tester) async {
    await DeviceSupport.setTheme('light');
    await DeviceSupport.seedAttempt(1);
    await DeviceSupport.launch(tester);
    debugPrint('RECORDING_READY');
    await hold(tester, 5000); // the host starts screenrecord

    // Levels 1 → 5 through the real victory flow.
    for (var i = 0; i < 5; i++) {
      await solve(tester);
      await tester.tap(find.byKey(VictoryPanel.nextKey));
      await hold(tester, 1200);
    }

    // Level 20 in dark mode: locked tiles refuse, two devices.
    await DeviceSupport.setTheme('dark');
    await DeviceSupport.seedAttempt(20);
    await DeviceSupport.launch(tester);
    final locked = DeviceSupport.game(tester).tiles.entries
        .firstWhere((e) => e.value.tile.locked)
        .key;
    await DeviceSupport.tapTile(tester, locked);
    await hold(tester, 900);
    await solve(tester, pace: 520);
    expect(find.byKey(VictoryPanel.nextKey), findsOneWidget);
    debugPrint('RECORDING_DONE');
    await hold(tester, 2500);
  });
}
