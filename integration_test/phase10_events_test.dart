import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/events/events_state.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

import 'support/prod_support.dart';

/// Phase 10 on a device (isolated profile, D-057): the events entry on
/// Home, the events sheet, a crate opened once and saved, and a real level
/// win charging the reactor. Screens go to `build/evidence/phase5_5/
/// screens/` (moved to `phase10/` by the runner).
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const beat = Duration(milliseconds: 900);

  for (final dark in [false, true]) {
    final theme = dark ? 'dark' : 'light';
    testWidgets('power events, $theme', (tester) async {
      Future<void> shot(String name) async {
        await tester.pump();
        await binding.takeScreenshot('phase5_5/screens/p10_${name}_$theme');
      }

      final profile = await ProdProfile.fresh('events_$theme');
      addTearDown(profile.dispose);
      await profile.prefs.setString('settings.theme_mode', theme);
      final now = DateTime.now().toUtc().millisecondsSinceEpoch;
      final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: now);
      final today = localDayAt(now);
      final scheduled = EventConfig.standard.scheduledOn(today);
      final reactor = scheduled.first.id;
      final challenge = scheduled[1];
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
          events: EventsState({
            reactor: const EventProgress(value: 21, claimed: {0}),
            challenge.id: EventProgress(
              value: challenge.template.milestones.first.target,
            ),
          }),
        ),
      );
      await binding.convertFlutterSurfaceToImage();
      await profile.launch(tester);
      await until(tester, find.byType(SigHomeScreen));
      await run(tester, beat);
      await shot('01_home_events');

      await tester.tap(
        find.bySemanticsLabel('Power events, a crate is ready to open'),
      );
      await run(tester, beat);
      await shot('02_events_sheet');

      await tester.tap(
        find.bySemanticsLabel('Energy crate at 20, ready to open'),
      );
      await run(tester, beat);
      await shot('03_crate_closed');
      final before = playerOf(tester).wallet.balance;
      await tester.tap(find.text('OPEN CRATE'));
      await run(tester, beat);
      await run(tester, const Duration(seconds: 4));
      await shot('04_crate_opened');
      final opened = playerOf(tester);
      expect(opened.wallet.balance, before + 40);
      expect(opened.events.of(reactor).claimed, {0, 1});
      await tester.tap(find.text('COLLECT'));
      await run(tester, beat);
      await shot('05_events_after');
      await tester.tap(find.text('CLOSE'));
      await run(tester, beat);

      // A real win charges the reactor by its stars, in the same save.
      await tester.tap(find.textContaining('PLAY  ·  LEVEL 30'));
      await run(tester, beat);
      final session = playerOf(tester).active!;
      final campaign = containerOf(tester).read(campaignProvider).value!;
      for (final cell in solutionTaps(campaign, session)) {
        await tapCell(tester, cell);
        await run(tester, const Duration(milliseconds: 260));
      }
      await run(tester, const Duration(seconds: 4));
      final won = playerOf(tester);
      final stars = won.progress.starsFor(session.levelId);
      expect(stars, greaterThan(0));
      expect(won.events.of(reactor).value, 21 + stars);
      await shot('06_level_won');
    });
  }
}
