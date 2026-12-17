import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/features/celebrations/sig_celebration_overlay.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/journey/journey_providers.dart';
import 'package:snap_circuit/features/journey/sig_journey_entry.dart';
import 'package:snap_circuit/features/journey/sig_journey_screen.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/game/boosters/booster_inventory.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/events/events_state.dart';
import 'package:snap_circuit/game/progression/player_journey.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';

import 'support/prod_support.dart';
import 'support/qa_support.dart';
import 'support/scene_support.dart';

/// Phase 18 final emulator QA, progression and stability (owner brief
/// 2026-12-17). Same rules as `phase18_qa_play_test.dart`.
/// `persist_a` leaves its profile behind for the host to force-stop the
/// app; `persist_b` reopens it in a new process.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const scene = String.fromEnvironment('SCENE', defaultValue: 'devices');
  const config = EconomyConfig.standard;

  void qaScene(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets('qa $name', (tester) async {
        if (await qaSceneChoice(scene) != name) return;
        step('start $name');
        await body(tester);
        step('end $name');
        await pause(tester, 1500);
        expectNoQaFailures();
      }, timeout: const Timeout(Duration(minutes: 25)));

  int revealed(WidgetTester tester, ProdProfile p) =>
      ProgressView.of(playerOf(tester).progress, p.campaign).revealedDevices;

  /// Wins the current level, then lets each celebration play; returns the
  /// celebration titles seen.
  Future<List<String>> winAndCelebrate(WidgetTester tester) async {
    await solveLevel(tester, gapMs: 300);
    final seen = <String>[];
    for (var t = 0; t < 40000; t += 200) {
      final card = find.byType(SigCelebrationOverlay);
      if (card.evaluate().isNotEmpty) {
        final tag = [
          'NEW DEVICE UNLOCKED',
          'SECTOR UNLOCKED',
          'NEW WORLD UNLOCKED',
        ].where((s) => find.text(s).evaluate().isNotEmpty).firstOrNull;
        seen.add(tag ?? 'other');
        await pause(tester, 3000);
        await shot(
          tester,
          'celebration_${seen.length}_${(tag ?? 'other').replaceAll(' ', '_')}',
        );
        final exit = [
          'CONTINUE',
          'ENTER SECTOR',
          'ENTER WORLD',
          'GREAT',
        ].map(find.text).firstWhere((f) => f.evaluate().isNotEmpty);
        await tester.tap(exit.first);
        await pause(tester, 1200);
        continue;
      }
      if (find.text('NEXT LEVEL').evaluate().isNotEmpty &&
          find.byType(SigCelebrationOverlay).evaluate().isEmpty &&
          seen.isNotEmpty) {
        await pause(tester, 1500);
        if (find.byType(SigCelebrationOverlay).evaluate().isEmpty) break;
      }
      await pause(tester, 200);
    }
    return seen;
  }

  Future<void> unlockAt(WidgetTester tester, String name, int level) async {
    final profile = await ProdProfile.fresh('qa_unlock_$name');
    addTearDown(profile.dispose);
    await profile.seedSeen(seededAt(level));
    await launchScene(tester, profile);
    final devices = revealed(tester, profile);
    await playFromHome(tester);
    final seen = await winAndCelebrate(tester);
    note('unlock.$name.seen', 'level $level: ${seen.join(', ')}');
    check(
      'unlock.$name.collection',
      revealed(tester, profile) == devices + 1,
      'collection $devices → ${revealed(tester, profile)}',
    );
    final celebrated = playerOf(tester).celebrated;
    // Same save, new launch: nothing is presented again.
    await profile.release();
    await launchScene(tester, profile);
    await pause(tester, 3000);
    check(
      'unlock.$name.once',
      find.byType(SigCelebrationOverlay).evaluate().isEmpty &&
          playerOf(tester).celebrated.containsAll(celebrated),
      'after a relaunch no celebration repeats',
    );
  }

  qaScene('devices', (tester) async {
    await unlockAt(tester, 'lamp_L10', 10);
    await unlockAt(tester, 'fan_L30', 30);
  });

  qaScene('sectors', (tester) async {
    await unlockAt(tester, 'sector_L100', 100);
    await unlockAt(tester, 'world_L500', 500);
    step('journey rewards, claimed once');
    final profile = await ProdProfile.fresh('qa_journey');
    addTearDown(profile.dispose);
    await profile.seedSeen(seededAt(263));
    await launchScene(tester, profile);
    final track = containerOf(tester).read(journeyRewardsProvider);
    final ready = playerOf(tester).claimableJourney(track).length;
    final coins0 = playerOf(tester).wallet.balance;
    await tester.tap(find.byType(SigJourneyEntry));
    await until(tester, find.byType(SigJourneyScreen));
    await pause(tester, 2500);
    await tester.tap(find.textContaining('CLAIM ALL'));
    await pause(tester, 5000);
    final coins1 = playerOf(tester).wallet.balance;
    check(
      'journey.claim',
      ready > 0 &&
          coins1 > coins0 &&
          playerOf(tester).claimableJourney(track).isEmpty,
      '$ready rewards claimed: $coins0 → $coins1 coins',
    );
    check(
      'journey.once',
      find.textContaining('CLAIM ALL').evaluate().isEmpty,
      'nothing left to claim',
    );
    await tester.tap(find.bySemanticsLabel('Back'));
    await until(tester, find.byType(SigHomeScreen));
    await profile.release();
    await launchScene(tester, profile);
    check(
      'journey.relaunch',
      playerOf(tester).wallet.balance == coins1 &&
          playerOf(tester).claimableJourney(track).isEmpty,
      'after a relaunch the balance is still $coins1, nothing claimable',
    );
  });

  qaScene('crates', (tester) async {
    final profile = await ProdProfile.fresh('qa_crates');
    addTearDown(profile.dispose);
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final reactor = EventConfig.standard.scheduledOn(localDayAt(now)).first;
    await profile.seedSeen(
      seededAt(30).copyWith(
        events: EventsState({reactor.id: const EventProgress(value: 60)}),
      ),
    );
    await launchScene(tester, profile);
    await tester.tap(find.bySemanticsLabel(RegExp('^Power events')).first);
    await pause(tester, 2500);
    for (final m in reactor.template.milestones) {
      final crate = find.bySemanticsLabel(
        'Energy crate at ${m.target}, ready to open',
      );
      if (crate.evaluate().isEmpty) {
        check('crate.${m.target}', false, 'crate not offered');
        continue;
      }
      final boosters = [
        for (final r in m.crate.contents)
          if (r is DailyBooster) r.booster.name,
      ];
      final p0 = playerOf(tester);
      await tester.ensureVisible(crate);
      await tester.tap(crate);
      await pause(tester, 1800);
      await tester.tap(find.text('OPEN CRATE'));
      await pause(tester, 3000);
      await shot(tester, 'crate_${m.target}_${m.crate.tier.name}');
      final p1 = playerOf(tester);
      final coins = p1.wallet.balance - p0.wallet.balance;
      final gained = {
        for (final b in BoosterType.values)
          if (p1.inventory.count(b) != p0.inventory.count(b))
            b.name: p1.inventory.count(b) - p0.inventory.count(b),
      };
      check(
        'crate.${m.target}.${m.crate.tier.name}',
        coins == m.crate.coins && gained.length == boosters.length,
        '+$coins coins, boosters $gained (crate holds ${m.crate.coins} '
            'coins, $boosters)',
      );
      await tester.tap(find.text('DONE'));
      await pause(tester, 1500);
      check(
        'crate.${m.target}.once',
        crate.evaluate().isEmpty,
        'the opened crate is no longer ready to open',
      );
    }
    await tester.tap(find.text('CLOSE').first);
    await pause(tester, 1500);

    step('daily reward');
    final d0 = playerOf(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^Daily reward')).first);
    await pause(tester, 2000);
    await tester.tap(find.textContaining('CLAIM').first);
    await pause(tester, 2500);
    final d1 = playerOf(tester);
    check(
      'daily.claim',
      d1.daily.claims == d0.daily.claims + 1,
      'claims ${d0.daily.claims} → ${d1.daily.claims}',
    );
    await tester.tapAt(const Offset(200, 40));
    await pause(tester, 1500);

    step('daily challenge');
    await tester.tap(
      find.bySemanticsLabel("Daily challenge, today's reward available"),
    );
    await until(
      tester,
      find.text('PLAY CHALLENGE'),
      limit: const Duration(seconds: 20),
    );
    await pause(tester, 2000);
    await tester.tap(find.text('PLAY CHALLENGE'));
    await until(tester, boardFinder(), limit: const Duration(seconds: 10));
    await pause(tester, 1500);
    final c0 = playerOf(tester);
    final campaign = containerOf(tester).read(playCampaignProvider)!;
    for (final cell in solutionTaps(campaign, c0.active!)) {
      await tapCell(tester, cell);
      await pause(tester, 300);
    }
    await until(
      tester,
      find.text('DAILY CHALLENGE COMPLETE'),
      limit: const Duration(seconds: 10),
    );
    await shot(tester, 'daily_challenge_complete');
    final c1 = playerOf(tester);
    check(
      'daily.challenge',
      c1.wallet.balance - c0.wallet.balance == config.dailyChallengeCoins &&
          c1.progress.unlockedLevel == c0.progress.unlockedLevel,
      '+${c1.wallet.balance - c0.wallet.balance} coins (rule '
          '${config.dailyChallengeCoins}), campaign untouched',
    );
    await tester.tap(find.text('DONE'));
    await pause(tester, 2500);
  });

  // Phase A: change settings through the UI, win levels, spend a
  // booster, then wait for the host to force-stop the app.
  qaScene('persist_a', (tester) async {
    final profile = await ProdProfile.fresh('qa_persist');
    await profile.seedSeen(
      seededAt(28).copyWith(inventory: BoosterInventory({BoosterType.hint: 2})),
    );
    await launchScene(tester, profile);
    step('settings');
    await tester.tap(find.bySemanticsLabel('Settings').first);
    await pause(tester, 2000);
    await tester.tap(find.bySemanticsLabel('DARK theme'));
    await pause(tester, 1500);
    await tester.tap(find.bySemanticsLabel('Music'));
    await pause(tester, 800);
    await tester.tap(find.bySemanticsLabel('Reduce motion'));
    await pause(tester, 1500);
    await tester.tap(find.bySemanticsLabel('Back').first);
    await pause(tester, 1500);
    await playFromHome(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^Hint, ')));
    await pause(tester, 2500);
    await solveLevel(tester, gapMs: 300);
    await until(tester, find.byType(SigVictory));
    await pause(tester, 1500);
    check(
      'reduced_motion.victory',
      tester.widget<SigVictory>(find.byType(SigVictory)).still,
      'with Reduce motion on, the victory panel is still',
    );
    await waitThroughCelebrations(tester, find.text('NEXT LEVEL'));
    await tester.tap(find.text('NEXT LEVEL'));
    await until(tester, boardFinder());
    await pause(tester, 1500);
    // Level 29 won; level 30 is in progress (two moves) when killed.
    final campaign = containerOf(tester).read(campaignProvider).value!;
    final taps = solutionTaps(campaign, playerOf(tester).active!);
    for (final cell in taps.take(2)) {
      await tapCell(tester, cell);
      await pause(tester, 500);
    }
    await pause(tester, 2000);
    final p = playerOf(tester);
    final expected = {
      'level': p.progress.unlockedLevel,
      'stars': p.progress.bestStars.values.fold(0, (a, b) => a + b),
      'coins': p.wallet.balance,
      'lives': p.lives.count,
      'hints': p.inventory.count(BoosterType.hint),
      'celebrated': p.celebrated.length,
      'active': p.active?.levelId,
      'moves': p.active?.movesUsed,
      'theme': profile.prefs.getString('settings.theme_mode'),
      'music': profile.prefs.getString('settings.music'),
      'reduced': profile.prefs.getString('settings.reduced_motion'),
    };
    File('${profile.dir.path}/expected.json')
        .writeAsStringSync(jsonEncode(expected));
    note('persist.expected', jsonEncode(expected));
    await profile.release();
    step('ready for force-stop');
    await pause(tester, 90000);
  });

  // Phase B: a new process after `am force-stop`.
  qaScene('persist_b', (tester) async {
    final profile = await ProdProfile.reopen('qa_persist');
    addTearDown(profile.dispose);
    final expected = jsonDecode(
      File('${profile.dir.path}/expected.json').readAsStringSync(),
    ) as Map<String, Object?>;
    await profile.launch(tester);
    await until(
      tester,
      find.byType(SigHomeScreen),
      limit: const Duration(seconds: 15),
    );
    await shot(tester, 'persist_home_after_force_stop');
    final p = playerOf(tester);
    final actual = {
      'level': p.progress.unlockedLevel,
      'stars': p.progress.bestStars.values.fold(0, (a, b) => a + b),
      'coins': p.wallet.balance,
      'lives': p.lives.count,
      'hints': p.inventory.count(BoosterType.hint),
      'celebrated': p.celebrated.length,
      'active': p.active?.levelId,
      'moves': p.active?.movesUsed,
      'theme': profile.prefs.getString('settings.theme_mode'),
      'music': profile.prefs.getString('settings.music'),
      'reduced': profile.prefs.getString('settings.reduced_motion'),
    };
    for (final k in expected.keys) {
      check(
        'persist.$k',
        '${expected[k]}' == '${actual[k]}',
        'before kill ${expected[k]}, after relaunch ${actual[k]}',
      );
    }
    check(
      'persist.theme.applied',
      Theme.of(tester.element(find.byType(SigHomeScreen))).brightness ==
          Brightness.dark,
      'the app opens in Dark mode',
    );

    step('resume level');
    await playFromHome(tester);
    note(
      'persist.resume',
      'level ${playerOf(tester).active?.levelId}, '
          '${playerOf(tester).active?.movesUsed} moves used after relaunch',
    );

    step('background now');
    final moves = playerOf(tester).active!.movesUsed;
    await pause(tester, 12000); // the host sends HOME, then reopens
    step('foreground again');
    await pause(tester, 2000);
    check(
      'lifecycle.resume',
      playerOf(tester).active?.movesUsed == moves &&
          boardFinder().evaluate().isNotEmpty,
      'after background and foreground the board and moves are intact',
    );

    step('rapid taps');
    final s = playerOf(tester).active!;
    final campaign = containerOf(tester).read(campaignProvider).value!;
    final idle = idleCell(campaign, s);
    final room = s.moveBudget - s.movesUsed - 1;
    final burst = room < 12 ? room : 12;
    for (var i = 0; i < burst; i++) {
      await tapCell(tester, idle);
      await tester.pump(const Duration(milliseconds: 40));
    }
    await pause(tester, 2500);
    check(
      'rapid.taps',
      playerOf(tester).active!.movesUsed == s.movesUsed + burst,
      '$burst taps 40 ms apart → ${playerOf(tester).active!.movesUsed - s.movesUsed} moves',
    );
    check('rapid.exceptions', tester.takeException() == null, 'no exception');
  });

  qaScene('audio', (tester) async {
    final profile = await ProdProfile.fresh('qa_audio');
    addTearDown(profile.dispose);
    await profile.seedSeen(seededAt(45));
    await launchScene(tester, profile);
    step('audio home music');
    await pause(tester, 6000);
    await playFromHome(tester);
    step('audio taps');
    final campaign = containerOf(tester).read(campaignProvider).value!;
    final taps = solutionTaps(campaign, playerOf(tester).active!);
    for (final cell in taps.take(taps.length - 1)) {
      await tapCell(tester, cell);
      await pause(tester, 700);
    }
    step('audio booster');
    await tester.tap(find.bySemanticsLabel(RegExp('^Undo, ')));
    await pause(tester, 1500);
    await tapCell(tester, solutionTaps(campaign, playerOf(tester).active!)[0]);
    await pause(tester, 800);
    step('audio victory');
    await solveLevel(tester, gapMs: 500);
    await pause(tester, 6000);
    step('audio music off');
    await profile.prefs.setString('settings.music', 'false');
    containerOf(tester)
        .read(preferencesControllerProvider.notifier)
        .setMusic(false);
    await pause(tester, 6000);
    step('audio sound off, music on');
    final prefs =
        containerOf(tester).read(preferencesControllerProvider.notifier)
          ..setMusic(true)
          ..setSound(false);
    await pause(tester, 6000);
    prefs.setSound(true);
    step('audio end');
    await pause(tester, 2000);
  });

  qaScene('soak', (tester) async {
    final profile = await ProdProfile.fresh('qa_soak');
    addTearDown(profile.dispose);
    await profile.seedSeen(seededAt(95, coins: 5000));
    await launchScene(tester, profile);
    await playFromHome(tester);
    const minutes = int.fromEnvironment('MINUTES', defaultValue: 16);
    final clock = Stopwatch()..start();
    final stats = FrameStats()..start();
    var wins = 0;
    var minute = 0;
    while (clock.elapsed < const Duration(minutes: minutes)) {
      await solveLevel(tester, gapMs: 380);
      await waitThroughCelebrations(tester, find.text('NEXT LEVEL'));
      wins++;
      await pause(tester, 2000);
      if (clock.elapsed.inMinutes > minute) {
        minute = clock.elapsed.inMinutes;
        note('soak.minute$minute', '$wins wins; ${stats.stop()}');
        stats.start();
      }
      await tester.tap(find.text('NEXT LEVEL'));
      await until(tester, boardFinder(), limit: const Duration(seconds: 10));
      await pause(tester, 1000);
    }
    note(
      'soak.end',
      '$wins levels won in ${clock.elapsed.inMinutes} min; '
          '${stats.stop()}',
    );
    check(
      'soak.exceptions',
      tester.takeException() == null,
      'no exception in $wins levels',
    );
  });
}
