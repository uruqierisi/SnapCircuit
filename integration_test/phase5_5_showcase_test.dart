import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';

import 'support/prod_support.dart';

/// A 60–90 s showcase of the production app for a screen recording
/// (`adb shell screenrecord`, started when this test logs SHOWCASE START).
/// Isolated profile seeded at level 36; everything shown is the real app.
void main() {
  // Real frames at the device's own pace: the recording shows true speed.
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('production showcase', (tester) async {
    final profile = await ProdProfile.fresh('showcase');
    addTearDown(profile.dispose);
    final campaign = profile.campaign;
    final fresh = PlayerState.initial(
      EconomyConfig.standard,
      nowMs: DateTime.now().toUtc().millisecondsSinceEpoch,
    );
    await profile.seedSeen(
      PlayerState(
        progress: ProgressState(
          unlockedLevel: 36,
          bestStars: {
            for (var n = 1; n < 36; n++) campaign.byNumber(n)!.id: 1 + n % 3,
          },
        ),
        wallet: fresh.wallet,
        lives: fresh.lives,
      ),
    );
    debugPrint('SHOWCASE START');
    // Time for the recorder to attach before the first frame matters.
    await Future<void>.delayed(const Duration(seconds: 4));
    final watch = Stopwatch()..start();

    Future<void> hold(int ms) async {
      await Future<void>.delayed(Duration(milliseconds: ms));
      await tester.pump();
    }

    Future<void> tap(Finder f, [int after = 1100]) async {
      await tester.tap(f.first);
      await hold(after);
    }

    Future<void> solve({int pace = 380}) async {
      // A level starts after the internet check (D-067): wait for it.
      for (var i = 0; i < 600 && playerOf(tester).active == null; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final s = playerOf(tester).active!;
      for (final p in solutionTaps(campaign, s)) {
        await tapCell(tester, p);
        await hold(pace);
      }
      await until(tester, find.byType(SigVictory));
      await hold(4200);
    }

    await profile.launch(tester);
    await until(tester, find.byType(SigHomeScreen));
    await hold(2500);

    // The map: sectors, milestones, then replay a completed level.
    await tap(find.bySemanticsLabel(RegExp('^LEVELS tab')), 1500);
    for (final dy in [-700.0, -700.0, 500.0]) {
      await tester.drag(find.byType(Scrollable).first, Offset(0, dy));
      await hold(1200);
    }
    await tap(
      find.bySemanticsLabel(RegExp(r'^Level \d+, completed')).hitTestable(),
    );
    await tap(find.textContaining('PLAY LEVEL'), 1300);
    await solve();
    await tap(find.text('NEXT LEVEL'), 1400);
    await solve(pace: 320);
    await tap(find.bySemanticsLabel('Pause'), 1300);
    await tap(find.text('MENU'), 1400);
    await tap(find.bySemanticsLabel(RegExp('^HOME tab')), 1400);

    // The current level.
    await tap(find.textContaining('PLAY  ·  LEVEL 36'), 1500);
    await solve(pace: 300);
    await tap(find.bySemanticsLabel('Pause'), 1200);
    await tap(find.text('MENU'), 1500);

    // Devices, then Dark mode and a few turns on level 37.
    await tap(find.bySemanticsLabel(RegExp('^DEVICES tab')), 2200);
    await tap(find.bySemanticsLabel(RegExp('^HOME tab')), 1000);
    await tap(find.bySemanticsLabel('Settings'), 1500);
    await tap(find.bySemanticsLabel('DARK theme'), 1800);
    await tap(find.bySemanticsLabel('Back'), 1800);
    await tap(find.textContaining('PLAY  ·  LEVEL 37'), 1500);
    final l37 = playerOf(tester).active!;
    for (final p in solutionTaps(campaign, l37).take(8)) {
      await tapCell(tester, p);
      await hold(450);
    }
    await hold(1500);
    debugPrint('SHOWCASE END after ${watch.elapsed.inSeconds} s');
    await tester.pumpWidget(const SizedBox.shrink());
    await profile.dispose();
    await hold(300);
  });
}
