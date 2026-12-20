import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/app/shell/hub_tab.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/features/progression/sig_map.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/shared/signature/booster_label.dart';

import 'support/frame_stats.dart';
import 'support/prod_support.dart';
import 'support/scene_support.dart';

/// Phase 18D Part 2 extended session (§7): a realistic 15–20 minute play
/// session on the isolated QA profile (test id, D-057; the owner's app
/// and save are never touched). Each round: Home and Ohmi, the store,
/// the level map, two or three real wins (rapid taps, a booster, an
/// honest loss and a retry on alternate rounds), back to Home, and a
/// theme change every other round. Before every third round the host
/// script sends the app to the background and brings it back when it
/// sees "SCENE background window". Frame timings are summarised per
/// round so drift over the session shows; the host samples memory,
/// temperatures and presentation separately.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const minutes = int.fromEnvironment('SESSION_MINUTES', defaultValue: 17);

  Finder tool(BoosterType b) => find.bySemanticsLabel(RegExp('^${b.label}, '));

  Future<void> win(WidgetTester tester, {bool next = true}) async {
    await solveLevel(tester, gapMs: 300);
    await waitThroughCelebrations(tester, find.text('NEXT LEVEL'));
    await pause(tester, 2500);
    if (!next) return;
    await tester.tap(find.text('NEXT LEVEL'));
    await until(tester, boardFinder(), limit: const Duration(seconds: 10));
    await pause(tester, 1000);
  }

  Future<void> round(WidgetTester tester, int i) async {
    step('round $i home');
    await pause(tester, 3000);
    await tester.tap(find.bySemanticsLabel('Ohmi, your lab robot'));
    await pause(tester, 2500);
    step('round $i store');
    await selectTab(tester, SigHubTab.store, 2500);
    for (final dy in const <double>[-350, -350, 700]) {
      await tester.drag(find.byType(Scrollable).first, Offset(0, dy));
      await pause(tester, 1500);
    }
    step('round $i map');
    await selectTab(tester, SigHubTab.levels, 3000);
    final map = find.descendant(
      of: find.byType(SigLevelMap),
      matching: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.up,
      ),
    );
    for (final dy in const <double>[-420, -420, 840]) {
      await tester.drag(map.first, Offset(0, dy));
      await pause(tester, 1800);
    }
    await selectTab(tester, SigHubTab.home, 2000);
    step('round $i play');
    await playFromHome(tester);
    final campaign = containerOf(tester).read(campaignProvider).value!;
    final spare = idleCell(campaign, playerOf(tester).active!);
    for (var k = 0; k < 4; k++) {
      await tapCell(tester, spare);
      await pause(tester, 90);
    }
    step('round $i rapid taps done');
    await pause(tester, 800);
    await win(tester);
    step('round $i booster');
    await tester.tap(tool(i.isEven ? BoosterType.hint : BoosterType.undo));
    await pause(tester, 2500);
    if (i.isOdd) {
      step('round $i out of moves');
      await runOutOfMoves(tester);
      await pause(tester, 3500);
      await tester.tap(find.text('RETRY'));
      step('round $i retry');
      await pause(tester, 3000);
    }
    await win(tester, next: false);
    step('round $i back home');
    await tester.tap(find.bySemanticsLabel('Pause'));
    await pause(tester, 1200);
    await tester.tap(find.text('MENU'));
    await until(tester, find.byType(SigHomeScreen));
    if (i.isOdd) {
      final light = i % 4 == 1;
      step('round $i theme ${light ? 'light' : 'dark'}');
      containerOf(tester)
          .read(themeModeControllerProvider.notifier)
          .select(light ? ThemeMode.light : ThemeMode.dark);
      await pause(tester, 2000);
    }
  }

  testWidgets('scene session', (tester) async {
    if (await qaSceneChoice('session') != 'session') return;
    final profile = await ProdProfile.fresh('p18d_session');
    addTearDown(profile.dispose);
    await profile.seedSeen(seededAt(95, coins: 5000));
    step('start session');
    await launchScene(tester, profile);
    final clock = Stopwatch()..start();
    for (var i = 0; clock.elapsed < const Duration(minutes: minutes); i++) {
      if (i > 0 && i % 3 == 0) {
        step('background window');
        await pause(tester, 12000);
        step('resumed');
      }
      final frames = FrameStats()..start();
      await round(tester, i);
      frames.stop();
      step(
        'frames round $i at ${clock.elapsed.inSeconds}s ${frames.summary()}',
      );
    }
    step('frames session done ${clock.elapsed.inSeconds}s');
    step('end session');
    await pause(tester, 1500);
  }, timeout: const Timeout(Duration(minutes: 40)));
}
