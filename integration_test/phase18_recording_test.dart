import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/app/shell/hub_tab.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

import 'support/prod_support.dart';

/// Phase 18 live tour for screen recording: the startup, the island Home
/// and Ohmi, map, album, store, spin and events, a won level with the
/// cheering mascot, then an honest out-of-moves, retry (one life spent)
/// and back Home. No screenshots; human-like pauses. Run on the isolated
/// test id (D-057) while `adb shell screenrecord` records:
///
///     flutter drive -P snapTestId=true --keep-app-running
///       --dart-define=TOUR=dark --driver=test_driver/integration_test.dart
///       --target=integration_test/phase18_recording_test.dart
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const tour = String.fromEnvironment('TOUR', defaultValue: 'light');

  PlayerState seeded() {
    final base = PlayerState.initial(
      EconomyConfig.standard,
      nowMs: DateTime.now().toUtc().millisecondsSinceEpoch,
    );
    return base.copyWith(
      progress: ProgressState(
        unlockedLevel: 140,
        bestStars: {
          for (var n = 1; n < 140; n++) CampaignStructure.levelId(n): 1 + n % 3,
        },
      ),
      wallet: Wallet(balance: 1500),
    );
  }

  void step(String name) => debugPrint('TOUR $name');

  Future<void> pause(WidgetTester tester, [int ms = 1200]) =>
      run(tester, Duration(milliseconds: ms));

  Future<void> tab(WidgetTester tester, SigHubTab t, [int ms = 2200]) async {
    containerOf(tester).read(hubTabProvider.notifier).select(t);
    await pause(tester, ms);
  }

  testWidgets('phase 18 tour ($tour)', (tester) async {
    final profile = await ProdProfile.fresh('p18_recording_$tour');
    addTearDown(profile.dispose);
    await profile.prefs.setString('settings.theme_mode', tour);
    // Sound effects stall the test binding on the emulator (Phase 18
    // QA notes); the recording has no audio track either way.
    await profile.prefs.setString('settings.sound', 'false');
    await profile.seedSeen(seeded());
    step('startup');
    await profile.launch(tester);
    await until(
      tester,
      find.byType(SigHomeScreen),
      limit: const Duration(seconds: 12),
    );
    containerOf(tester)
        .read(themeModeControllerProvider.notifier)
        .select(tour == 'dark' ? ThemeMode.dark : ThemeMode.light);
    step('home');
    await pause(tester, 5000);
    await tester.tap(find.bySemanticsLabel('Ohmi, your lab robot'));
    await pause(tester, 2500);

    step('map');
    await tab(tester, SigHubTab.levels);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 500));
    await pause(tester, 2000);

    step('devices');
    await tab(tester, SigHubTab.devices);
    await tester.tap(
      find.bySemanticsLabel(RegExp(r', unlocked(, new)?$')).first,
    );
    await pause(tester, 3000);
    await tester.tap(find.bySemanticsLabel('Back'));
    await pause(tester);

    step('store');
    await tab(tester, SigHubTab.store, 3000);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await pause(tester, 2000);

    step('spin');
    await tab(tester, SigHubTab.home, 1500);
    await tester.tap(find.bySemanticsLabel(RegExp('^Power spin')).first);
    await pause(tester, 2000);
    await tester.tap(find.textContaining('FREE TODAY'));
    await pause(tester, 7000);
    await tester.tapAt(const Offset(200, 30)); // the sheet's barrier
    await pause(tester, 1500);

    step('events');
    await tester.tap(find.bySemanticsLabel(RegExp('^Power events')).first);
    await pause(tester, 3000);
    await tester.tap(find.text('CLOSE'));
    await pause(tester, 1500);

    step('play');
    await tester.tap(find.textContaining('PLAY  ·  LEVEL'));
    await until(tester, boardFinder(), limit: const Duration(seconds: 10));
    await pause(tester, 2000);
    final campaign = containerOf(tester).read(campaignProvider).value!;
    for (final cell in solutionTaps(campaign, playerOf(tester).active!)) {
      await tapCell(tester, cell);
      await pause(tester, 480);
    }
    step('victory');
    await pause(tester, 5000);

    step('next level, out of moves');
    await tester.tap(find.text('NEXT LEVEL'));
    await until(tester, boardFinder(), limit: const Duration(seconds: 10));
    await pause(tester, 2000);
    final session = playerOf(tester).active!;
    final idle = idleCell(campaign, session);
    for (var i = 0; i < session.moveBudget; i++) {
      await tapCell(tester, idle);
      await pause(tester, 260);
    }
    step('failure');
    await pause(tester, 4000);
    await tester.tap(find.text('RETRY'));
    step('retry');
    await pause(tester, 4000);

    step('home again');
    await tester.binding.handlePopRoute();
    await pause(tester, 4000);
  });
}
