import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/app/shell/hub_tab.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/journey/sig_journey_entry.dart';
import 'package:snap_circuit/features/journey/sig_journey_screen.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/features/progression/sig_map.dart';
import 'package:snap_circuit/game/boosters/booster_planner.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/events/events_state.dart';
import 'package:snap_circuit/game/solver/circuit_solver.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/shared/signature/booster_label.dart';

import 'support/frame_stats.dart';
import 'support/prod_support.dart';
import 'support/scene_support.dart';

/// Phase 18 hardware recording scenes (owner update, 2026-12-15). One
/// scene per run, chosen with `--dart-define=SCENE=<name>` (and
/// `THEME=dark`), recorded from the host with scrcpy. Live frames only:
/// no screenshots, no surface conversion, real-time pacing. Isolated test
/// id and profile (D-057); the owner's app and save are never touched.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const scene = String.fromEnvironment('SCENE', defaultValue: 'home');

  void sceneTest(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets('scene $name', (tester) async {
        // One prebuilt APK serves every scene: `debug.snapqa.scene`
        // (`<scene>:<theme>`) wins over the defines (Phase 18B).
        if (await qaSceneChoice(scene) != name) return;
        step('start $name');
        final frames = FrameStats()..start();
        await body(tester);
        frames.stop();
        step('frames $name ${frames.summary()}');
        step('end $name');
        await pause(tester, 1500);
      }, timeout: const Timeout(Duration(minutes: 9)));

  Future<ProdProfile> open(WidgetTester tester, String name, int level) async {
    final profile = await ProdProfile.fresh('p18hw_$name');
    addTearDown(profile.dispose);
    await profile.seedSeen(seededAt(level));
    await launchScene(tester, profile);
    return profile;
  }

  sceneTest('home', (tester) async {
    await open(tester, 'home', 140);
    await pause(tester, 9000);
    await tester.tap(find.bySemanticsLabel('Ohmi, your lab robot'));
    await pause(tester, 4000);
    await tester.tap(find.bySemanticsLabel('Ohmi, your lab robot'));
    await pause(tester, 9000);
  });

  sceneTest('gameplay', (tester) async {
    // Uninterrupted: levels 95–110 back to back (7×7 boards from 100).
    await open(tester, 'gameplay', 95);
    await playFromHome(tester);
    final clock = Stopwatch()..start();
    const minutes = int.fromEnvironment('MINUTES', defaultValue: 4);
    while (clock.elapsed < const Duration(minutes: minutes)) {
      await solveLevel(tester, gapMs: 380);
      await waitThroughCelebrations(tester, find.text('NEXT LEVEL'));
      await pause(tester, 2600);
      await tester.tap(find.text('NEXT LEVEL'));
      await until(tester, boardFinder(), limit: const Duration(seconds: 10));
      await pause(tester, 1200);
    }
  });

  // One launch per victory: an in-process relaunch skips the startup flow.
  for (final (level, name) in [
    (261, 'normal'),
    (268, 'hard'),
    (269, 'super_hard'),
  ]) {
    sceneTest('victory_$name', (tester) async {
      await open(tester, 'v_$name', level);
      await playFromHome(tester);
      await solveLevel(tester, gapMs: 330);
      await pause(tester, 6500);
    });
  }

  // Phase 18D Part 2: the finished Super Hard victory held still, so the
  // phone's cost of the resting victory screen can be measured alone.
  sceneTest('victory_hold', (tester) async {
    await open(tester, 'v_hold', 269);
    await playFromHome(tester);
    await solveLevel(tester, gapMs: 330);
    await pause(tester, 4000);
    step('hold');
    final held = FrameStats()..start();
    await pause(tester, 15000);
    held.stop();
    step('frames hold ${held.summary()}');
  });

  sceneTest('failure', (tester) async {
    await open(tester, 'failure', 140);
    await playFromHome(tester);
    await runOutOfMoves(tester);
    step('out of moves');
    await pause(tester, 4500);
    await tester.tap(find.text('RETRY'));
    step('retry, one life spent');
    await pause(tester, 4500);
    await solveLevel(tester);
    await pause(tester, 5000);
  });

  // Phase 18C Part 2: coins buy extra moves; the energy flies to the
  // moves counter and play continues.
  sceneTest('failure_moves', (tester) async {
    await open(tester, 'failure_moves', 140);
    await playFromHome(tester);
    await runOutOfMoves(tester);
    step('out of moves');
    await pause(tester, 4000);
    await tester.tap(find.textContaining(RegExp(r'^\+\d+ MOVES$')));
    step('extra moves');
    await pause(tester, 4500);
    await solveLevel(tester);
    await pause(tester, 5000);
  });

  sceneTest('boosters', (tester) async {
    await open(tester, 'boosters', 45);
    await playFromHome(tester);
    Finder tool(BoosterType b) =>
        find.bySemanticsLabel(RegExp('^${b.label}, '));
    final campaign = containerOf(tester).read(campaignProvider).value!;
    await tapCell(tester, solutionTaps(campaign, playerOf(tester).active!)[0]);
    await pause(tester, 900);
    step('undo');
    await tester.tap(tool(BoosterType.undo));
    await pause(tester, 2200);
    step('hint');
    await tester.tap(tool(BoosterType.hint));
    await pause(tester, 3500);
    final s = playerOf(tester).active!;
    final target = BoosterPlanner.targetFor(
      s.puzzle,
      witness: campaign.byId(s.levelId)!.solution.board,
      solved: CircuitSolver.solve(
        s.puzzle,
        limits: BoosterPlanner.interactiveLimits,
      ),
    )!;
    final wrong = BoosterPlanner.hammerTargets(s.puzzle.board, target);
    step('hammer');
    await tester.tap(tool(BoosterType.hammer));
    await pause(tester, 1500);
    await tapCell(tester, wrong.keys.first);
    await pause(tester, 2500);
    step('free turn');
    await tester.tap(tool(BoosterType.freeTurn));
    await pause(tester, 1200);
    await tapCell(tester, solutionTaps(campaign, playerOf(tester).active!)[0]);
    await pause(tester, 2200);
    step('shuffle');
    await tester.tap(tool(BoosterType.shuffle));
    await pause(tester, 3500);
  });

  sceneTest('store', (tester) async {
    await open(tester, 'store', 263);
    await selectTab(tester, SigHubTab.store, 3500);
    for (var i = 0; i < 4; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -350));
      await pause(tester, 2200);
    }
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 1600));
    await pause(tester, 2000);
    // Phase 18B: the confirmation panel and the purchase celebration.
    final pack = find.bySemanticsLabel(
      RegExp(r'^Buy \d+ × \w+ for \d+ coins$'),
    );
    await tester.ensureVisible(pack.first);
    await pause(tester, 800);
    await tester.tap(pack.first);
    await pause(tester, 2500);
    await tester.tap(find.textContaining('BUY FOR'));
    await pause(tester, 4000);
  });

  sceneTest('spin', (tester) async {
    await open(tester, 'spin', 263);
    await tester.tap(find.bySemanticsLabel(RegExp('^Power spin')).first);
    await pause(tester, 2200);
    await tester.tap(find.text('SPIN  ·  FREE TODAY'));
    await pause(tester, 7000);
    await tester.tap(find.text('COLLECT'));
    await pause(tester, 3000);
  });

  sceneTest('crate', (tester) async {
    final profile = await ProdProfile.fresh('p18hw_crate');
    addTearDown(profile.dispose);
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final scheduled = EventConfig.standard.scheduledOn(localDayAt(now));
    await profile.seedSeen(
      seededAt(30).copyWith(
        events: EventsState({
          scheduled.first.id: const EventProgress(value: 21, claimed: {0}),
        }),
      ),
    );
    await launchScene(tester, profile);
    await tester.tap(
      find.bySemanticsLabel('Power events, a crate is ready to open'),
    );
    await pause(tester, 2200);
    await tester.tap(
      find.bySemanticsLabel('Energy crate at 20, ready to open'),
    );
    await pause(tester, 2000);
    await tester.tap(find.text('OPEN CRATE'));
    await pause(tester, 5000);
    await tester.tap(find.text('COLLECT'));
    await pause(tester, 2000);
  });

  sceneTest('device_sector', (tester) async {
    // A real win of level 10: device, then sector celebration.
    final profile = await ProdProfile.fresh('p18hw_unlock');
    addTearDown(profile.dispose);
    await profile.seed(seededAt(10));
    await launchScene(tester, profile);
    await playFromHome(tester);
    await solveLevel(tester, gapMs: 300);
    await waitThroughCelebrations(
      tester,
      find.text('NEXT LEVEL'),
      watchMs: 5000,
    );
    await pause(tester, 2500);
  });

  sceneTest('world', (tester) async {
    // A real win of level 500 completes World 1.
    await open(tester, 'world', 500);
    await playFromHome(tester);
    await solveLevel(tester, gapMs: 300);
    await waitThroughCelebrations(
      tester,
      find.text('NEXT LEVEL'),
      watchMs: 5500,
    );
    await pause(tester, 2500);
  });

  // Phase 18D: a real win of level 300 completes World 1 · Sector 3,
  // played as the full-screen Sector Complete.
  sceneTest('sector', (tester) async {
    await open(tester, 'sector', 300);
    await playFromHome(tester);
    await solveLevel(tester, gapMs: 300);
    await waitThroughCelebrations(
      tester,
      find.text('NEXT LEVEL'),
      watchMs: 5500,
    );
    await pause(tester, 2500);
  });

  // Phase 18D: a booster pack the wallet cannot pay for (isolated QA
  // profile with 20 coins; nothing is charged).
  sceneTest('insufficient', (tester) async {
    final profile = await ProdProfile.fresh('p18hw_short');
    addTearDown(profile.dispose);
    await profile.seedSeen(seededAt(263, coins: 20));
    await launchScene(tester, profile);
    await selectTab(tester, SigHubTab.store, 3000);
    final pack = find.bySemanticsLabel(
      RegExp(r'^Buy \d+ × \w+ for \d+ coins$'),
    );
    await tester.ensureVisible(pack.first);
    await pause(tester, 1200);
    await tester.tap(pack.first);
    step('not enough coins');
    await pause(tester, 4500);
    await tester.tap(find.text('OK'));
    step('back to the store');
    await pause(tester, 3000);
  });

  // Phase 18D: quick repeated taps on one tile (each a counted move),
  // then the level solved at a brisk pace.
  sceneTest('rapid', (tester) async {
    await open(tester, 'rapid', 140);
    await playFromHome(tester);
    final campaign = containerOf(tester).read(campaignProvider).value!;
    final session = playerOf(tester).active!;
    final spare = idleCell(campaign, session);
    // Four quick turns bring the tile back where it started.
    for (var i = 0; i < 4; i++) {
      await tapCell(tester, spare);
      await pause(tester, 90);
    }
    step('rapid taps done');
    await pause(tester, 1500);
    await solveLevel(tester, gapMs: 160);
    await pause(tester, 5000);
  });

  sceneTest('journey', (tester) async {
    await open(tester, 'journey', 263);
    await tester.tap(find.byType(SigJourneyEntry));
    await until(tester, find.byType(SigJourneyScreen));
    await pause(tester, 2500);
    await tester.tap(find.textContaining('CLAIM ALL'));
    await pause(tester, 4000);
    // Phase 18B: one consolidated reveal of everything claimed.
    await tester.tap(find.text('COLLECT'));
    await pause(tester, 2500);
    await tester.tap(find.bySemanticsLabel('Back'));
    await until(tester, find.byType(SigHomeScreen));
    await pause(tester, 3000);
  });

  // Phase 18.11: the level map around a world gate, scrolled by hand.
  sceneTest('map', (tester) async {
    await open(tester, 'map', 496);
    await selectTab(tester, SigHubTab.levels, 6000);
    // Phase 18D: drag the map's own list (vertical, reversed), not the
    // last Scrollable on screen, which was the sector bar.
    final map = find.descendant(
      of: find.byType(SigLevelMap),
      matching: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.up,
      ),
    );
    // Level 496 sits under the world gate, so drag toward the earlier
    // levels (finger up); the Back pill then points up to level 496.
    for (var i = 0; i < 4; i++) {
      await tester.drag(map.first, const Offset(0, -420));
      await pause(tester, 2600);
    }
    step('back to my level');
    await tester.tap(find.bySemanticsLabel('Back to level 496'));
    await pause(tester, 6000);
  });

  // Phase 18.11 showcase: Home and Ohmi, the map, then three wins in a
  // row (normal, hard, super hard), one uninterrupted take.
  sceneTest('showcase', (tester) async {
    await open(tester, 'showcase', 267);
    await pause(tester, 7000);
    await tester.tap(find.bySemanticsLabel('Ohmi, your lab robot'));
    await pause(tester, 3500);
    await selectTab(tester, SigHubTab.levels, 5000);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 500));
    await pause(tester, 3000);
    await selectTab(tester, SigHubTab.home, 3000);
    await playFromHome(tester);
    for (var i = 0; i < 3; i++) {
      await solveLevel(tester, gapMs: 360);
      await waitThroughCelebrations(tester, find.text('NEXT LEVEL'));
      await pause(tester, 5500);
      if (i == 2) break;
      await tester.tap(find.text('NEXT LEVEL'));
      await until(tester, boardFinder(), limit: const Duration(seconds: 10));
      await pause(tester, 1500);
    }
  });
}
