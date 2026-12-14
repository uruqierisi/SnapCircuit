import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/player_celebrations.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

import 'support/prod_support.dart';

/// Phase 16 on a device (isolated profile, D-057): a player who finished
/// the original 100 levels continues at 101, and an advanced player wins
/// a generated level through real board taps. Segments load lazily.
/// Screens go to `build/evidence/phase5_5/screens/p16_*`.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const beat = Duration(milliseconds: 900);

  Future<void> playThrough(WidgetTester tester, int level, String name) async {
    final profile = await ProdProfile.fresh('p16_$name');
    addTearDown(profile.dispose);
    expect(
      profile.campaign.length,
      greaterThanOrEqualTo(level),
      reason: 'the shipped index must include level $level',
    );
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final seeded = PlayerState.initial(EconomyConfig.standard, nowMs: now)
        .copyWith(
          progress: ProgressState(
            unlockedLevel: level,
            bestStars: {
              for (var n = 1; n < level; n++)
                CampaignStructure.levelId(n): 1 + n % 3,
            },
          ),
        );
    // Everything already reached was celebrated before (no backlog).
    final full = profile.campaign;
    await profile.seed(
      seeded.markCelebrated(
        seeded.pendingCelebrations(full, EventConfig.standard),
      ),
    );
    await binding.convertFlutterSurfaceToImage();
    final boot = Stopwatch()..start();
    await profile.launch(tester);
    await until(tester, find.byType(SigHomeScreen));
    boot.stop();
    await run(tester, beat);
    await binding.takeScreenshot('phase5_5/screens/p16_${name}_01_home');

    final open = Stopwatch()..start();
    await tester.tap(find.text('PLAY  ·  LEVEL $level'));
    await until(tester, boardFinder(), limit: const Duration(seconds: 10));
    open.stop();
    await run(tester, beat);
    final session = playerOf(tester).active!;
    expect(session.levelId, CampaignStructure.levelId(level));
    await binding.takeScreenshot('phase5_5/screens/p16_${name}_02_board');

    final campaign = containerOf(tester).read(campaignProvider).value!;
    for (final cell in solutionTaps(campaign, session)) {
      await tapCell(tester, cell);
      await run(tester, const Duration(milliseconds: 220));
    }
    await run(tester, const Duration(milliseconds: 2400));
    await binding.takeScreenshot('phase5_5/screens/p16_${name}_03_won');
    final after = playerOf(tester);
    // The last level unlocks nothing further: the cap is the campaign.
    expect(
      after.progress.unlockedLevel,
      level < campaign.length ? level + 1 : level,
    );
    expect(
      after.progress.bestStars[CampaignStructure.levelId(level)],
      greaterThan(0),
    );
    // Screenshots replace reportData, so timings go to the device log.
    debugPrint(
      'P16_TIMING level=$level boot_to_home_ms=${boot.elapsedMilliseconds} '
      'tap_to_board_ms=${open.elapsedMilliseconds} '
      'segments=${campaign.loadedSegments.toList()..sort()}',
    );
  }

  testWidgets('finished level 100 continues at 101', (tester) async {
    await playThrough(tester, 101, 'l101');
  });

  // Representative advanced levels: one per late tier, and the last.
  for (final level in [2101, 5001, 7501, 10000]) {
    testWidgets('advanced level $level plays and wins', (tester) async {
      await playThrough(tester, level, 'l$level');
    });
  }
}
