import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/shared/signature/sig_failure.dart';
import 'package:snap_circuit/shared/signature/sig_panels.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';

import 'support/prod_support.dart';

/// Every production screen in Light and Dark on a device, from a seeded,
/// isolated profile (`build/evidence/phase5_5/screens/`). The seeds are
/// test fixtures; the screens, engine and save code are the real app.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const beat = Duration(milliseconds: 900);

  /// Level 45 is current: levels 1–44 completed, four devices revealed.
  /// With fewer than five lives, the next life is [regenLeft] away.
  PlayerState midCampaign(
    Campaign campaign, {
    int lives = 5,
    Duration? regenLeft,
  }) {
    final fresh = PlayerState.initial(
      EconomyConfig.standard,
      nowMs: DateTime.now().toUtc().millisecondsSinceEpoch,
    );
    return PlayerState(
      progress: ProgressState(
        unlockedLevel: 45,
        bestStars: {
          for (var n = 1; n < 45; n++) campaign.byNumber(n)!.id: 1 + n % 3,
        },
      ),
      wallet: fresh.wallet,
      lives: lives >= 5
          ? const LivesState.full(5)
          : LivesState(
              count: lives,
              regenAnchorMs:
                  DateTime.now().toUtc().millisecondsSinceEpoch -
                  (EconomyConfig.standard.lifeRegen -
                          (regenLeft ?? EconomyConfig.standard.lifeRegen))
                      .inMilliseconds,
            ),
    );
  }

  for (final dark in [false, true]) {
    final theme = dark ? 'dark' : 'light';
    testWidgets('production screens, $theme', (tester) async {
      // The surface is converted once per test (reset in between).
      var converted = false;
      Future<void> shot(String name) async {
        if (!converted) {
          await binding.convertFlutterSurfaceToImage();
          converted = true;
        }
        await tester.pump();
        await binding.takeScreenshot('phase5_5/screens/${name}_$theme');
      }

      Future<void> tap(Finder f) async {
        await tester.tap(f.first);
        await run(tester, beat);
      }

      final profile = await ProdProfile.fresh('screens_$theme');
      addTearDown(profile.dispose);
      await profile.prefs.setString(
        'settings.theme_mode',
        dark ? 'dark' : 'light',
      );
      final campaign = profile.campaign;
      // Three lives, the next one 2 minutes 30 seconds away.
      await profile.seedSeen(
        midCampaign(
          campaign,
          lives: 3,
          regenLeft: const Duration(minutes: 2, seconds: 30),
        ),
      );
      // Convert first: it takes long enough to miss the splash otherwise.
      await binding.convertFlutterSurfaceToImage();
      converted = true;
      await profile.launch(tester);
      await run(tester, const Duration(milliseconds: 420));
      await shot('00_studio_intro');
      await run(tester, const Duration(milliseconds: 1100));
      await shot('01_splash');
      await until(tester, find.byType(SigHomeScreen));
      await run(tester, beat);
      await shot('02_menu');

      await tap(find.bySemanticsLabel(RegExp('^LEVELS tab')));
      await run(tester, beat);
      await shot('03_map');
      await tap(find.bySemanticsLabel(RegExp('^Level 45, play')));
      await shot('03b_level_sheet');
      await tester.binding.handlePopRoute();
      await run(tester, beat);
      await tap(find.bySemanticsLabel(RegExp('^DEVICES tab')));
      await shot('04_devices');
      await tap(find.bySemanticsLabel(RegExp(r', unlocked(, new)?$')));
      await shot('05_device_detail');
      await tap(find.bySemanticsLabel('Back'));
      await tap(find.bySemanticsLabel(RegExp(r', unlocks at lv \d+$')));
      await shot('05b_device_locked');
      await tap(find.bySemanticsLabel('Back'));
      await tap(find.bySemanticsLabel(RegExp('^HOME tab')));
      await tap(find.bySemanticsLabel('Settings'));
      await shot('06_settings');
      await tap(find.bySemanticsLabel('Back'));
      await tap(find.bySemanticsLabel(RegExp('^STORE tab')));
      await shot('06b_store');
      await tap(find.bySemanticsLabel('Buy 3 × Undo for 40 coins'));
      await shot('06c_store_confirm');
      await tap(find.text('CANCEL'));
      await tap(find.bySemanticsLabel(RegExp('^HOME tab')));
      await tap(find.bySemanticsLabel('Profile'));
      await shot('06d_profile');
      await tap(find.bySemanticsLabel('Back'));

      await tap(find.textContaining('PLAY  ·  LEVEL 45'));
      await shot('07_gameplay_l45');
      await tap(find.bySemanticsLabel('Pause'));
      await shot('08_pause');
      await tap(find.text('RESUME'));

      final session = playerOf(tester).active!;
      final idle = idleCell(campaign, session);
      for (var i = 0; i < session.moveBudget; i++) {
        await tapCell(tester, idle);
        await run(tester, const Duration(milliseconds: 120));
      }
      await until(tester, find.byType(SigFailure));
      await run(tester, beat);
      await shot('09_out_of_moves');
      await tester.tap(find.text('RETRY'));
      await run(tester, const Duration(seconds: 3));

      final retry = playerOf(tester).active!;
      for (final p in solutionTaps(campaign, retry)) {
        await tapCell(tester, p);
        await run(tester, const Duration(milliseconds: 120));
      }
      await until(tester, find.byType(SigVictory));
      await run(tester, const Duration(milliseconds: 1500));
      await shot('10_victory_sequence');
      await run(tester, const Duration(seconds: 3));
      await shot('11_victory_final');

      // Out of lives: a profile with none left.
      await tester.pumpWidget(const SizedBox.shrink());
      await profile.seedSeen(midCampaign(campaign, lives: 0));
      await profile.launch(tester);
      await until(tester, find.byType(SigHomeScreen));
      await run(tester, beat);
      await tap(find.textContaining('PLAY  ·  LEVEL'));
      await until(tester, find.byType(SigOutOfLives));
      await run(tester, beat);
      await shot('12_out_of_lives');

      // A 7×7 multichannel board (the last level) and a mid-size one.
      for (final n in [100, 64]) {
        await tester.pumpWidget(const SizedBox.shrink());
        final state = midCampaign(campaign);
        await profile.seedSeen(
          PlayerState(
            progress: ProgressState(
              unlockedLevel: n,
              bestStars: {
                for (var k = 1; k < n; k++) campaign.byNumber(k)!.id: 2,
              },
            ),
            wallet: state.wallet,
            lives: state.lives,
          ),
        );
        await profile.launch(tester);
        await until(tester, find.byType(SigHomeScreen));
        await run(tester, beat);
        await tap(find.textContaining('PLAY  ·  LEVEL $n'));
        await shot('13_gameplay_l$n');
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
