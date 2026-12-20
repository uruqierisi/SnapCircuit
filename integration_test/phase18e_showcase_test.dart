import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/features/ads/ad_providers.dart';
import 'package:snap_circuit/features/ads/power_charge/power_charge_phase.dart';
import 'package:snap_circuit/features/ads/power_charge/sig_power_charge_chrome.dart';
import 'package:snap_circuit/features/ads/sig_dev_ad_sheet.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';
import 'package:snap_circuit/services/ads/ad_service.dart';
import 'package:snap_circuit/services/ads/dev_ad_service.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

import 'support/frame_stats.dart';
import 'support/prod_support.dart';
import 'support/scene_support.dart';

/// Phase 18E emulator showcase. One scene per run (`debug.snapqa.scene`,
/// `<scene>:<theme>`), recorded live from the host with scrcpy; the host
/// cuts clips at the `SCENE clip <name>` / `SCENE cut` markers. Isolated
/// test id and profile (D-057). Videos are the development fake
/// (DevAdService): QA only, never in a release build.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const scene = String.fromEnvironment('SCENE', defaultValue: 'tier_12');

  void sceneTest(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets('scene $name', (tester) async {
        if (await qaSceneChoice(scene) != name) return;
        step('start $name');
        final frames = FrameStats()..start();
        await body(tester);
        frames.stop();
        step('frames $name ${frames.summary()}');
        step('end $name');
        await pause(tester, 1500);
      }, timeout: const Timeout(Duration(minutes: 9)));

  Future<DevAdService> open(
    WidgetTester tester,
    String name,
    int level, {
    bool reducedMotion = false,
  }) async {
    final profile = await ProdProfile.fresh('p18e_$name');
    addTearDown(profile.dispose);
    await profile.seedSeen(seededAt(level));
    await profile.prefs.setString(
      PreferencesController.reducedMotionKey,
      '$reducedMotion',
    );
    final ads = DevAdService(presentDevAd);
    await ads.initialize();
    await launchScene(
      tester,
      profile,
      extra: [adServiceProvider.overrideWithValue(ads)],
    );
    return ads;
  }

  Future<void> clip(String name, Future<void> Function() body) async {
    // Device epoch ms (the emulator shares the host clock): the host
    // cuts the recording at these marks.
    step('clip $name @${DateTime.now().millisecondsSinceEpoch}');
    await body();
    step('cut @${DateTime.now().millisecondsSinceEpoch}');
  }

  /// NEXT LEVEL, answering a development interstitial if one shows.
  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.text('NEXT LEVEL'));
    await pause(tester, 1500);
    if (find.text('CONTINUE').evaluate().isNotEmpty) {
      await tester.tap(find.text('CONTINUE').first);
      await pause(tester, 1200);
    }
  }

  Future<void> win(WidgetTester tester, {int gapMs = 380}) async {
    await solveLevel(tester, gapMs: gapMs);
    await waitThroughCelebrations(tester, find.text('NEXT LEVEL'));
    await pause(tester, 2400);
  }

  // Each identity tier: its first level and the next one.
  for (final level in [12, 21, 51, 101, 201, 351, 501]) {
    sceneTest('tier_$level', (tester) async {
      await open(tester, 'tier_$level', level);
      await playFromHome(tester);
      await clip('energy_l$level', () => win(tester));
      await next(tester);
      await until(tester, boardFinder(), limit: const Duration(seconds: 10));
      await pause(tester, 1200);
      if (level == 12) {
        // A connection broken and restored on a lit circuit (Phase 18E
        // discharge), then the level finished.
        await clip('break_discharge', () async {
          final campaign = containerOf(tester).read(campaignProvider).value!;
          final taps = solutionTaps(campaign, playerOf(tester).active!);
          if (taps.length < 2) return;
          for (final cell in taps.take(taps.length - 1)) {
            await tapCell(tester, cell);
            await pause(tester, 420);
          }
          await pause(tester, 900);
          // Break the lit path with one turn, then UNDO (free) restores
          // it: no move budget is risked.
          await tapCell(tester, taps[taps.length - 2]);
          await pause(tester, 1800);
          await tester.tap(find.text('UNDO'));
          await pause(tester, 1800);
        });
      }
      await clip('energy_l${level + 1}', () => win(tester));
    });
  }

  sceneTest('victories', (tester) async {
    await open(tester, 'victories', 268);
    await playFromHome(tester);
    await clip('victory_hard', () => win(tester, gapMs: 330));
    await next(tester);
    await until(tester, boardFinder(), limit: const Duration(seconds: 10));
    await pause(tester, 1200);
    await clip('victory_super_hard', () => win(tester, gapMs: 330));
  });

  sceneTest('multi', (tester) async {
    // Level 72: the first three-network level; then 73.
    await open(tester, 'multi', 72);
    await playFromHome(tester);
    await clip('networks_l72', () => win(tester));
    await next(tester);
    await until(tester, boardFinder(), limit: const Duration(seconds: 10));
    await pause(tester, 1200);
    await clip('networks_l73', () => win(tester));
  });

  sceneTest('reduced_motion', (tester) async {
    await open(tester, 'reduced', 269, reducedMotion: true);
    await playFromHome(tester);
    await clip('reduced_motion_victory', () => win(tester, gapMs: 330));
  });

  sceneTest('charge_manual', (tester) async {
    final ads = await open(tester, 'charge', 140);
    final entry = find.bySemanticsLabel(RegExp('^Power charge'));
    final watch = find.textContaining(RegExp('WATCH VIDEO|TRY AGAIN'));
    Future<void> watchVideo(String answer) async {
      await tester.tap(watch);
      await until(tester, find.text(answer));
      await pause(tester, 1800);
      await tester.tap(find.text(answer));
      await pause(tester, 4200);
    }

    await clip('charge_home_entry', () => pause(tester, 3500));
    await clip('charge_open', () async {
      await tester.tap(entry);
      await until(tester, find.text(SigPowerChargeChrome.title));
      await pause(tester, 3500);
    });
    await clip('charge_video_1', () => watchVideo('FINISH VIEW'));
    await clip('charge_closed_early', () => watchVideo('CLOSE EARLY'));
    await clip('charge_unavailable', () async {
      // No fill from now on, and the video that reloaded after the last
      // view is gone (a loaded video would still play, rightly).
      ads.noFill = true;
      await ads.load(AdKind.rewarded);
      await tester.tap(watch);
      // No fill: the flow waits for a video (up to 8 s), then says so.
      await until(
        tester,
        find.text(PowerChargePhase.unavailable.message!),
        limit: const Duration(seconds: 15),
      );
      await pause(tester, 2500);
      ads.noFill = false;
    });
    // Offline comes from the real connectivity monitor, not the ad fake;
    // the state is covered by host renders (power_charge_render_test).
    await clip('charge_video_2', () => watchVideo('FINISH VIEW'));
    await clip('charge_video_3_complete', () async {
      await watchVideo('FINISH VIEW');
      await pause(tester, 2000);
    });
    await clip('charge_home_complete', () async {
      await tester.tap(find.bySemanticsLabel('Close'));
      await pause(tester, 3500);
    });
  });

  sceneTest('charge_auto', (tester) async {
    // Three wins in a session; at NEXT after the third, POWER CHARGE
    // opens by itself (once a day), and closes back to the next level.
    await open(tester, 'auto', 30);
    await playFromHome(tester);
    for (var i = 0; i < 3; i++) {
      await win(tester);
      if (i < 2) {
        await next(tester);
        await until(tester, boardFinder(), limit: const Duration(seconds: 10));
        await pause(tester, 1000);
      }
    }
    await clip('charge_auto_open', () async {
      await tester.tap(find.text('NEXT LEVEL'));
      await until(tester, find.text(SigPowerChargeChrome.title));
      await pause(tester, 4000);
    });
    await clip('charge_auto_close', () async {
      await tester.tap(find.bySemanticsLabel('Close'));
      await until(tester, boardFinder(), limit: const Duration(seconds: 10));
      await pause(tester, 2500);
    });
  });

  for (final (name, level) in [('sector', 300), ('world', 500)]) {
    sceneTest(name, (tester) async {
      await open(tester, name, level);
      await playFromHome(tester);
      await clip('${name}_complete', () async {
        await solveLevel(tester, gapMs: 300);
        await waitThroughCelebrations(
          tester,
          find.text('NEXT LEVEL'),
          watchMs: 5500,
        );
        await pause(tester, 2000);
      });
    });
  }

  sceneTest('campaign', (tester) async {
    // A real win of level 10,000 completes the campaign.
    await open(tester, 'campaign', 10000);
    await playFromHome(tester);
    await clip('campaign_complete', () async {
      await solveLevel(tester, gapMs: 300);
      // The last level has no NEXT LEVEL: wait for its victory banner.
      await waitThroughCelebrations(
        tester,
        find.textContaining(RegExp(r'LEVEL( \d+)? COMPLETE$')),
        watchMs: 7000,
      );
      await pause(tester, 2000);
    });
  });

  sceneTest('themes', (tester) async {
    // Light and Dark switched live on Home and on the board.
    await open(tester, 'themes', 140);
    final theme = containerOf(tester)
        .read(themeModeControllerProvider.notifier);
    await clip('theme_transitions', () async {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        theme.select(mode);
        await pause(tester, 2600);
      }
      await playFromHome(tester);
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        theme.select(mode);
        await pause(tester, 2600);
      }
    });
  });

  sceneTest('home', (tester) async {
    await open(tester, 'home', 140);
    await clip('home', () => pause(tester, 6000));
  });
}
