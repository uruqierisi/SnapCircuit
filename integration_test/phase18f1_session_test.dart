import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/events/events_state.dart';
import 'package:snap_circuit/game/progression/campaign_reset.dart';
import 'package:snap_circuit/game/progression/player_state.dart';

import 'phase18f1_crate_scene.dart' as crate;
import 'phase18f1_fresh_rec_scene.dart' as fresh_rec;
import 'phase18f1_stability_scene.dart' as stability;
import 'support/frame_stats.dart';
import 'support/prod_support.dart';
import 'support/qa_support.dart' show check, expectNoQaFailures, note;
import 'support/scene_support.dart';

/// Phase 18F.1 §15 first-session audit on the emulator. One QA APK runs
/// the scene named by `debug.snapqa.scene`:
///
/// * `first_a`: a brand-new player (Profile A), levels 1-20 through the
///   real UI with legal moves only, an honest loss and retry on level 7;
/// * `first_b`: a representative private-reset save (Profile B), made by
///   the production [CampaignReset] from a level-31 player with coins,
///   boosters and event progress, replaying levels 1-6;
/// * `crate` (§16): see `phase18f1_crate_scene.dart`;
/// * `stability` (§18): see `phase18f1_stability_scene.dart`;
/// * `fresh_rec` (§21.1): see `phase18f1_fresh_rec_scene.dart`.
///
/// Every popup between a win and the next board is logged
/// (`SCENE popup <level> <label>`), so popup sequencing is measured, not
/// assumed. Emulator only, isolated test id and profile (D-057).
void main() {
  // The real device surface, drawn live (without it the scenes ran on
  // the plain live-test binding at 800 × 600, letterboxed).
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  crate.main();
  stability.main();
  fresh_rec.main();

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
        expectNoQaFailures();
      }, timeout: const Timeout(Duration(minutes: 30)));

  int level(WidgetTester tester) =>
      int.tryParse(playerOf(tester).active?.levelId.substring(1) ?? '') ?? 0;

  int hints(WidgetTester tester) =>
      playerOf(tester).inventory.count(BoosterType.hint);

  /// Wins the current level and logs every popup until NEXT LEVEL.
  Future<void> winLogged(WidgetTester tester, int n) async {
    await pause(tester, 1400);
    await solveLevel(tester, gapMs: n < 6 ? 850 : 600);
    final popups = await celebrationsUntil(tester, find.text('NEXT LEVEL'));
    for (final p in popups) {
      step('popup $n $p');
    }
    note('popups-$n', '${popups.length} before NEXT LEVEL: $popups');
    await pause(tester, 1800);
  }

  Future<void> next(WidgetTester tester, int n) async {
    final clock = Stopwatch()..start();
    await tester.tap(find.text('NEXT LEVEL'));
    final popups = await celebrationsUntil(tester, boardFinder());
    for (final p in popups) {
      step('popup ${n + 1}-intro $p');
    }
    note('next-$n', 'board after ${clock.elapsedMilliseconds} ms');
    await pause(tester, 600);
  }

  sceneTest('first_a', (tester) async {
    final profile = await ProdProfile.fresh('p18f1_first_a');
    addTearDown(profile.dispose);
    final boot = Stopwatch()..start();
    await launchScene(tester, profile);
    // launchScene holds 1.5 s on Home after it appears (driver pacing).
    note('boot', 'Home after ${boot.elapsedMilliseconds - 1500} ms (app)');
    await pause(tester, 2500);
    final play = Stopwatch()..start();
    await playFromHome(tester);
    note('first-board', 'board ${play.elapsedMilliseconds} ms after PLAY');
    var lost = false;
    var granted = false;
    while (level(tester) <= 20 && level(tester) > 0) {
      final n = level(tester);
      step('level $n');
      if (n == 7 && !lost) {
        lost = true;
        final before = playerOf(tester).lives.count;
        step('honest loss $n');
        await runOutOfMoves(tester);
        await until(tester, find.text('RETRY'));
        await pause(tester, 2500);
        await tester.tap(find.text('RETRY'));
        // The old board stays mounted under the panel, so wait for the
        // saved count itself (the save lands before the heart cracks).
        for (var i = 0; i < 50 && playerOf(tester).lives.count == before; i++) {
          await pause(tester, 200);
        }
        final after = playerOf(tester).lives.count;
        for (
          var i = 0;
          i < 50 && find.text('RETRY').evaluate().isNotEmpty;
          i++
        ) {
          await pause(tester, 200);
        }
        check('retry-life', after == before - 1, 'lives $before -> $after');
        await pause(tester, 1200);
      }
      final hintsBefore = hints(tester);
      final streak = playerOf(tester).overcharge.streak;
      await winLogged(tester, n);
      final gained = hints(tester) - hintsBefore;
      note(
        'streak-$n',
        'streak $streak -> ${playerOf(tester).overcharge.streak}'
            ', hints +$gained',
      );
      if (streak == 4 && !granted) {
        granted = true;
        check('optionB-grant', gained == 1, 'fifth win in a row: +$gained');
      } else if (streak == 4) {
        // Option B pays at most one Hint per local day.
        check(
          'optionB-daily-cap',
          gained == 0,
          'second streak today: +$gained',
        );
      }
      if (n == 20) break;
      await next(tester, n);
    }
    step('first_a done at level ${level(tester)}');
  });

  sceneTest('first_b', (tester) async {
    final profile = await ProdProfile.fresh('p18f1_first_b');
    addTearDown(profile.dispose);
    final today = localDayAt(DateTime.now().millisecondsSinceEpoch);
    final reactor = EventConfig.standard.scheduledOn(today).first;
    final old = seededAt(31, coins: 2400).copyWith(
      events: EventsState.empty.put(reactor.id, const EventProgress(value: 5)),
    );
    final reset = CampaignReset.apply(old);
    check(
      'reset-preserves',
      CampaignReset.violations(old, reset).isEmpty,
      '${CampaignReset.violations(old, reset)}',
    );
    await profile.seedSeen(reset);
    await launchScene(tester, profile);
    await pause(tester, 2500);
    final start = playerOf(tester);
    await playFromHome(tester);
    for (var n = 1; n <= 6; n++) {
      step('level $n');
      final before = playerOf(tester);
      await winLogged(tester, n);
      final after = playerOf(tester);
      _replayChecks(n, before, after, start);
      if (n < 6) await next(tester, n);
    }
    final end = playerOf(tester);
    check(
      'journey-kept',
      '${end.rewards.journey.toJson()}' == '${start.rewards.journey.toJson()}',
      'journey claims unchanged by replays',
    );
    step('first_b done');
  });
}

/// Profile B: a replay pays only stars above the pre-reset baseline, and
/// Overcharge grants nothing on replayed levels (G-10).
void _replayChecks(
  int n,
  PlayerState before,
  PlayerState after,
  PlayerState s,
) {
  final id = 'c${n.toString().padLeft(3, '0')}';
  final baseline = s.progress.rewardBaseline(id);
  final stars = after.progress.starsFor(id);
  final coins = after.wallet.balance - before.wallet.balance;
  note('replay-$n', 'stars $stars (paid before $baseline), coins +$coins');
  if (stars <= baseline) {
    check('replay-no-pay-$n', coins == 0, 'no repeat first-clear: +$coins');
  }
  final hints =
      after.inventory.count(BoosterType.hint) -
      before.inventory.count(BoosterType.hint);
  check('replay-no-grant-$n', hints <= 0, 'no Overcharge hint on replay');
}
