import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/events/events_state.dart';
import 'package:snap_circuit/game/progression/overcharge_state.dart';
import 'package:snap_circuit/game/progression/player_state.dart';

import 'support/prod_support.dart';
import 'support/scene_support.dart';

/// Phase 18F.1 §21 focused before/after clips and showcase footage.
///
/// This file compiles against both the Phase 18F code (51bf40d, built in a
/// worktree as the "before" APK) and the 18F.1 code ("after"), so both
/// sides run the same seeds, levels and taps. One scene per run, chosen by
/// `debug.snapqa.scene`; emulator only, isolated test id and profile
/// (D-057). Inputs are legal taps from the level's own solution; nothing
/// injects a win.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  void scene(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets('scene $name', (tester) async {
        if (await qaSceneChoice('none') != name) return;
        step('start $name');
        await body(tester);
        step('end $name');
        await pause(tester, 1500);
      }, timeout: const Timeout(Duration(minutes: 12)));

  Future<void> open(WidgetTester tester, String name, PlayerState seed) async {
    final profile = await ProdProfile.fresh('p18f1_clip_$name');
    addTearDown(profile.dispose);
    await profile.seedSeen(seed);
    await launchScene(tester, profile);
    await pause(tester, 1500);
  }

  Future<void> win(WidgetTester tester, {int holdMs = 9000}) async {
    await pause(tester, 1200);
    await solveLevel(tester, gapMs: 650);
    await pause(tester, holdMs);
  }

  // §7: the lives shown on Out of Moves and while the heart cracks.
  scene('clip_retry', (tester) async {
    await open(tester, 'retry', seededAt(45));
    await playFromHome(tester);
    await runOutOfMoves(tester);
    await until(tester, find.text('RETRY'));
    await pause(tester, 3000);
    await tester.tap(find.text('RETRY'));
    await until(tester, boardFinder(), limit: const Duration(seconds: 10));
    await pause(tester, 4000);
  });

  // §9 and §10: victory hierarchy and Ohmi beside the board.
  scene('clip_victory', (tester) async {
    await open(tester, 'victory', seededAt(52));
    await playFromHome(tester);
    await pause(tester, 2500);
    await win(tester, holdMs: 11000);
  });

  // §11: the fifth win in a row from a player who never reset.
  scene('clip_overcharge', (tester) async {
    await open(
      tester,
      'overcharge',
      seededAt(30)
          .copyWith(overcharge: const OverchargeState(streak: 4, best: 4)),
    );
    await playFromHome(tester);
    await win(tester, holdMs: 12000);
  });

  // §8: coins counted on the victory panel, the HUD and Home agree.
  scene('clip_counter', (tester) async {
    await open(tester, 'counter', seededAt(19, coins: 480));
    await playFromHome(tester);
    await win(tester);
    await waitThroughCelebrations(tester, find.text('NEXT LEVEL'));
    await tester.tap(find.text('NEXT LEVEL'));
    await waitThroughCelebrations(tester, boardFinder());
    await pause(tester, 2500);
    await tester.tap(find.bySemanticsLabel('Pause').first);
    await pause(tester, 1500);
    await tester.tap(find.text('MENU'));
    await pause(tester, 5000);
  });

  // §16: an Energy Crate opened with one tap, then collected.
  scene('clip_crate', (tester) async {
    final today = localDayAt(DateTime.now().millisecondsSinceEpoch);
    final reactor = EventConfig.standard.scheduledOn(today).first;
    await open(
      tester,
      'crate',
      seededAt(30, coins: 900).copyWith(
        events: EventsState({reactor.id: const EventProgress(value: 20)}),
      ),
    );
    await tester.tap(find.text('EVENTS'));
    await pause(tester, 2500);
    await tester.tap(
      find.bySemanticsLabel(RegExp('^Energy crate at .*ready to open')).first,
    );
    await pause(tester, 2500);
    await tester.tap(find.text('OPEN CRATE'));
    await until(
      tester,
      find.text('COLLECT'),
      limit: const Duration(seconds: 20),
    );
    await pause(tester, 3500);
    await tester.tap(find.text('COLLECT'));
    await pause(tester, 4000);
  });

  // Showcase: the densest board (7 × 7, six devices) and a late level.
  for (final level in [190, 420]) {
    scene('sc_level_$level', (tester) async {
      await open(tester, 'level$level', seededAt(level, coins: 2500));
      await playFromHome(tester);
      await pause(tester, 2000);
      await win(tester, holdMs: 9000);
    });
  }

  // Showcase: the Living World at several points of the campaign.
  for (final level in [1, 2, 11, 31, 101]) {
    scene('sc_home_$level', (tester) async {
      await open(tester, 'home$level', seededAt(level));
      await pause(tester, 7000);
    });
  }
}
