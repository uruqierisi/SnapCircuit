import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/progression/overcharge_state.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/shared/signature/booster_label.dart';

import 'phase18f_compare_test.dart' as compare;
import 'support/frame_stats.dart';
import 'support/prod_support.dart';
import 'support/scene_support.dart';

/// Phase 18F final evidence (brief §23): one QA APK runs every scene,
/// chosen per run by `debug.snapqa.scene` (`<scene>:<theme>`):
///
/// * the before/after comparison scenes (`phase18f_compare_test.dart`);
/// * `fresh_session`: a brand-new player from the studio intro and level
///   1, in real time, through the real UI and legal moves only (the
///   level's solution, tapped at a human pace, plus an honest loss and
///   boosters as they unlock). No save edit, no skip. Input is automated
///   and labelled as such;
/// * `sc_*`: focused showcase scenes for what a first session does not
///   reach, on seeded QA profiles (labelled QA in the manifest).
///
/// Emulator only, isolated test id and profile (D-057).
void main() {
  compare.main();
  const minutes = int.fromEnvironment('SESSION_MINUTES', defaultValue: 12);

  void sceneTest(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets('scene $name', (tester) async {
        if (await qaSceneChoice('none') != name) return;
        step('start $name');
        final frames = FrameStats()..start();
        await body(tester);
        frames.stop();
        step('frames $name ${frames.summary()}');
        step('end $name');
        await pause(tester, 1500);
      }, timeout: const Timeout(Duration(minutes: 30)));

  Finder tool(BoosterType b) => find.bySemanticsLabel(RegExp('^${b.label}, '));

  Future<void> win(WidgetTester tester, {int gapMs = 700}) async {
    await pause(tester, 1600); // reading the board
    await solveLevel(tester, gapMs: gapMs);
    await waitThroughCelebrations(tester, find.text('NEXT LEVEL'));
    await pause(tester, 2400);
  }

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.text('NEXT LEVEL'));
    await pause(tester, 1500);
    await waitThroughCelebrations(tester, boardFinder());
    await until(tester, boardFinder(), limit: const Duration(seconds: 10));
    await pause(tester, 800);
  }

  Future<void> home(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Pause'));
    await pause(tester, 1200);
    await tester.tap(find.text('MENU'));
    await until(tester, find.byType(SigHomeScreen));
    await waitThroughCelebrations(
      tester,
      find.textContaining('PLAY  ·  LEVEL'),
    );
    await pause(tester, 4500);
  }

  int level(WidgetTester tester) =>
      int.tryParse(playerOf(tester).active?.levelId.substring(1) ?? '') ?? 0;

  sceneTest('fresh_session', (tester) async {
    final profile = await ProdProfile.fresh('p18f_fresh');
    addTearDown(profile.dispose);
    await launchScene(tester, profile);
    await pause(tester, 3000);
    await playFromHome(tester);
    final clock = Stopwatch()..start();
    var round = 0;
    var frames = FrameStats()..start();
    var lost = false;
    while (clock.elapsed < const Duration(minutes: minutes)) {
      final n = level(tester);
      step('level $n @${clock.elapsed.inSeconds}s');
      if (n == 7 && !lost) {
        // An honest loss: every move on a tile the solution never turns.
        lost = true;
        step('honest loss $n');
        await runOutOfMoves(tester);
        await until(tester, find.text('RETRY'));
        await pause(tester, 3000);
        await tester.tap(find.text('RETRY'));
        await until(tester, boardFinder(), limit: const Duration(seconds: 10));
        await pause(tester, 1500);
      }
      if (n == 9 || n == 17) {
        // Undo, once unlocked: a turn taken back.
        final campaign = containerOf(tester).read(campaignProvider).value!;
        await tapCell(tester, idleCell(campaign, playerOf(tester).active!));
        await pause(tester, 900);
        await tester.tap(tool(BoosterType.undo));
        step('undo $n');
        await pause(tester, 1500);
      }
      if (n == 13) {
        await tester.tap(tool(BoosterType.hint));
        step('hint $n');
        await pause(tester, 2500);
      }
      await win(tester, gapMs: n < 6 ? 900 : 650);
      round++;
      if (round % 5 == 0) {
        step('home after $n');
        await home(tester);
        frames.stop();
        step('frames block $round ${frames.summary()}');
        frames = FrameStats()..start();
        await playFromHome(tester);
      } else {
        await next(tester);
      }
    }
    frames.stop();
    step('frames block end ${frames.summary()}');
    step('session done ${clock.elapsed.inSeconds}s at level ${level(tester)}');
  });

  Future<void> open(
    WidgetTester tester,
    String name,
    int at, {
    int streak = 0,
  }) async {
    final profile = await ProdProfile.fresh('p18f_$name');
    addTearDown(profile.dispose);
    final seed = seededAt(at);
    await profile.seedSeen(
      seed.copyWith(
        overcharge: OverchargeState(streak: streak, best: streak),
      ),
    );
    await launchScene(tester, profile);
    await pause(tester, 3500);
  }

  // Living World: level 5 switches the reactor on, then Home shows it.
  sceneTest('sc_world', (tester) async {
    await open(tester, 'world', 5);
    await playFromHome(tester);
    await win(tester);
    await home(tester);
  });

  // Plasma Green: the preview on 20, the discovery on 21.
  sceneTest('sc_discovery', (tester) async {
    await open(tester, 'discovery', 20);
    await playFromHome(tester);
    await win(tester);
    await next(tester);
    await pause(tester, 3500);
    await win(tester);
  });

  // CLUTCH: level 30 won with its last move. The spare moves go in whole
  // turns on a tile the solution never turns (legal input; the board is
  // unchanged by them), then the solution's last tap uses the last move.
  // Level 30 also switches the beacon on (Living World).
  sceneTest('sc_clutch', (tester) async {
    await open(tester, 'clutch', 30);
    await playFromHome(tester);
    await pause(tester, 1600);
    final campaign = containerOf(tester).read(campaignProvider).value!;
    final session = playerOf(tester).active!;
    final slack = session.moveBudget - solutionTaps(campaign, session).length;
    final needed = solutionTaps(campaign, session).toSet();
    final board = session.puzzle.board;
    final spare = board.positions.firstWhere((p) {
      final t = board.tileAt(p);
      return !t.locked &&
          !needed.contains(p) &&
          t.type.period > 1 &&
          slack % t.type.period == 0;
    });
    step('clutch spare $slack on $spare');
    for (var i = 0; i < slack; i++) {
      await tapCell(tester, spare);
      await pause(tester, 650);
    }
    await solveLevel(tester, gapMs: 750);
    await waitThroughCelebrations(tester, find.text('NEXT LEVEL'));
    await pause(tester, 4000);
    await home(tester);
  });

  // OVERCHARGE: a fourth win, then the fifth (OVERCHARGED!), then Home.
  sceneTest('sc_overcharge', (tester) async {
    await open(tester, 'overcharge', 50, streak: 3);
    await playFromHome(tester);
    await win(tester, gapMs: 450);
    await next(tester);
    await win(tester, gapMs: 450);
    await home(tester);
  });
}
