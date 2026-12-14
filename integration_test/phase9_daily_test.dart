import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';

import 'support/prod_support.dart';

/// Phase 9 on a device (isolated profile, D-057): the daily reward is
/// claimed and saved, and today's challenge is built off the UI thread,
/// played through the real board and paid once. Screens go to
/// `build/evidence/phase5_5/screens/` (moved to `phase9/` by the runner).
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const beat = Duration(milliseconds: 900);
  final report = <String, Object?>{};
  tearDownAll(() => binding.reportData = {...?binding.reportData, ...report});

  for (final dark in [false, true]) {
    final theme = dark ? 'dark' : 'light';
    testWidgets('daily systems, $theme', (tester) async {
      Future<void> shot(String name) async {
        await tester.pump();
        await binding.takeScreenshot('phase5_5/screens/p9_${name}_$theme');
      }

      final profile = await ProdProfile.fresh('daily_$theme');
      addTearDown(profile.dispose);
      await profile.prefs.setString('settings.theme_mode', theme);
      final now = DateTime.now().toUtc().millisecondsSinceEpoch;
      final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: now);
      final today = localDayAt(now);
      await profile.seedSeen(
        PlayerState(
          progress: ProgressState(
            unlockedLevel: 30,
            bestStars: {
              for (var n = 1; n < 30; n++)
                profile.campaign.byNumber(n)!.id: 1 + n % 3,
            },
          ),
          wallet: fresh.wallet,
          lives: fresh.lives,
          // Two earlier claims and three active days in the window.
          daily: DailyState(
            claims: 2,
            lastClaimDay: today - 1,
            activeDays: [today - 3, today - 2, today - 1],
          ),
        ),
      );
      await binding.convertFlutterSurfaceToImage();
      await profile.launch(tester);
      await until(tester, find.byType(SigHomeScreen));
      await run(tester, beat);
      await shot('01_home_daily');

      await tester.tap(find.bySemanticsLabel('Daily reward, ready to claim'));
      await run(tester, beat);
      await shot('02_daily_sheet');
      await tester.tap(find.text('CLAIM 1 × HINT'));
      await run(tester, beat);
      final claimed = playerOf(tester);
      expect(claimed.daily.claims, 3);
      expect(claimed.daily.voltage(today, 7), 4);
      await shot('03_daily_claimed');

      final watch = Stopwatch()..start();
      await tester.tap(
        find.bySemanticsLabel("Daily challenge, today's reward available"),
      );
      await until(
        tester,
        find.text('PLAY CHALLENGE'),
        limit: const Duration(seconds: 20),
      );
      await until(
        tester,
        find.byWidgetPredicate((w) => w is Text && w.data == 'BOARD'),
        limit: const Duration(seconds: 20),
      );
      report['challenge_ready_ms_$theme'] = watch.elapsedMilliseconds;
      await run(tester, beat);
      await shot('04_challenge_sheet');
      await tester.tap(find.text('PLAY CHALLENGE'));
      await run(tester, beat);
      await shot('05_challenge_board');

      final c = containerOf(tester);
      final session = playerOf(tester).active!;
      expect(DailyIds.dayOf(session.levelId), today);
      final campaign = c.read(playCampaignProvider)!;
      for (final cell in solutionTaps(campaign, session)) {
        await tapCell(tester, cell);
        await run(tester, const Duration(milliseconds: 260));
      }
      await until(
        tester,
        find.text('DAILY CHALLENGE COMPLETE'),
        limit: const Duration(seconds: 10),
      );
      await run(tester, const Duration(milliseconds: 2600));
      await shot('06_challenge_won');
      final won = playerOf(tester);
      expect(won.daily.challengeDay, today);
      expect(
        won.wallet.balance,
        claimed.wallet.balance + EconomyConfig.standard.dailyChallengeCoins,
      );
      expect(won.progress.unlockedLevel, 30, reason: 'campaign untouched');
      await tester.tap(find.text('DONE'));
      await run(tester, beat);
      await shot('07_home_after');
    });
  }
}
