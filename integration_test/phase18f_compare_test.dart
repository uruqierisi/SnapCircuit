import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support/frame_stats.dart';
import 'support/prod_support.dart';
import 'support/scene_support.dart';

/// Phase 18F before/after comparison (brief §23.3). The same scenes, the
/// same levels and the same taps run on the pre-18F build (37641f6) and
/// on the Phase 18F build; the host records each run with scrcpy. One
/// scene per run (`debug.snapqa.scene`, `<scene>:<theme>`). Emulator
/// only, isolated test id and profile (D-057).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  void sceneTest(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets('scene $name', (tester) async {
        if (await qaSceneChoice('cmp_rotation') != name) return;
        step('start $name');
        final frames = FrameStats()..start();
        await body(tester);
        frames.stop();
        step('frames $name ${frames.summary()}');
        step('end $name');
        await pause(tester, 1500);
      }, timeout: const Timeout(Duration(minutes: 9)));

  Future<void> open(WidgetTester tester, String name, int level) async {
    final profile = await ProdProfile.fresh('p18f_$name');
    addTearDown(profile.dispose);
    await profile.seedSeen(seededAt(level));
    await launchScene(tester, profile);
  }

  Future<void> clip(String name, Future<void> Function() body) async {
    step('clip $name @${DateTime.now().millisecondsSinceEpoch}');
    await body();
    step('cut @${DateTime.now().millisecondsSinceEpoch}');
  }

  Future<void> win(WidgetTester tester, {int gapMs = 420}) async {
    await solveLevel(tester, gapMs: gapMs);
    await waitThroughCelebrations(tester, find.text('NEXT LEVEL'));
    await pause(tester, 2600);
  }

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.text('NEXT LEVEL'));
    await pause(tester, 1500);
    if (find.text('CONTINUE').evaluate().isNotEmpty) {
      await tester.tap(find.text('CONTINUE').first);
      await pause(tester, 1200);
    }
    await until(tester, boardFinder(), limit: const Duration(seconds: 10));
    await pause(tester, 1200);
  }

  // Rotation feel on real moves only (no wasted moves): level 13 solved
  // slowly (one turn at a time), level 14 solved with rapid taps.
  sceneTest('cmp_rotation', (tester) async {
    await open(tester, 'rotation', 13);
    await playFromHome(tester);
    await clip('rotation_slow_l13', () async {
      await solveLevel(tester, gapMs: 750);
    });
    await clip('victory_normal_l13', () async {
      await waitThroughCelebrations(tester, find.text('NEXT LEVEL'));
      await pause(tester, 2600);
    });
    await next(tester);
    await clip('rotation_rapid_l14', () => win(tester, gapMs: 110));
  });

  // Electricity and devices: one move lights two devices (52), then
  // three networks (72).
  sceneTest('cmp_multi', (tester) async {
    await open(tester, 'multi', 52);
    await playFromHome(tester);
    await clip('multi_l52', () => win(tester));
    await next(tester);
  });

  sceneTest('cmp_networks', (tester) async {
    await open(tester, 'networks', 72);
    await playFromHome(tester);
    await clip('networks_l72', () => win(tester));
  });

  // Hard (268) and Super Hard (269) victories.
  sceneTest('cmp_prestige', (tester) async {
    await open(tester, 'prestige', 268);
    await playFromHome(tester);
    await clip('victory_hard_l268', () => win(tester, gapMs: 330));
    await next(tester);
    await clip('victory_super_hard_l269', () => win(tester, gapMs: 330));
  });

  // Out of Moves, retry with a heart, then the level won.
  sceneTest('cmp_failure', (tester) async {
    await open(tester, 'failure', 45);
    await playFromHome(tester);
    await clip('failure_l45', () async {
      await runOutOfMoves(tester);
      await until(tester, find.text('RETRY'));
      await pause(tester, 2500);
      await tester.tap(find.text('RETRY'));
      await until(tester, boardFinder(), limit: const Duration(seconds: 10));
      await pause(tester, 1500);
    });
    await clip('after_retry_l45', () => win(tester));
  });

  // Home and the world early in the campaign, and later in sector 1.
  for (final level in [1, 4, 11, 31]) {
    sceneTest('cmp_home_$level', (tester) async {
      await open(tester, 'home_$level', level);
      await clip('home_l$level', () => pause(tester, 6000));
    });
  }

  // The first-session start: level 1 played from Home.
  sceneTest('cmp_first', (tester) async {
    await open(tester, 'first', 1);
    await playFromHome(tester);
    await clip('first_l1', () => win(tester, gapMs: 700));
    await next(tester);
    await clip('first_l2', () => win(tester, gapMs: 600));
  });
}
