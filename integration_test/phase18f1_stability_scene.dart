import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/shell/hub_tab.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';
import 'package:snap_circuit/game/boosters/booster_inventory.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/shared/signature/booster_label.dart';

import 'support/frame_stats.dart';
import 'support/prod_support.dart';
import 'support/qa_support.dart' show check, expectNoQaFailures, note;
import 'support/scene_support.dart';

/// Phase 18F.1 §18: an extended stability session on the emulator.
///
/// Rounds of real play repeat until [_activeTarget] of *active* time has
/// passed (time the app spends in the background does not count). Each
/// round: Home → PLAY → two consecutive victories (with any milestone
/// celebration) → Home, a booster on a fresh board, an honest loss and
/// RETRY on odd rounds, Store, Power Spin (spun on the first round,
/// opened and closed later), a theme switch, sound and music muted and
/// restored, and a host-driven background/resume (`SCENE bg`).
///
/// After every round it logs `SCENE mem` (process RSS and the image
/// cache) and `SCENE frames round<N>` (engine FrameTimings), so growth
/// over the session is measured, not assumed. Emulator only, isolated
/// test id and profile (D-057).
void main() {
  const name = 'p18f1_stability';
  const activeTarget = Duration(minutes: 18);

  Finder tool(BoosterType b) => find.bySemanticsLabel(RegExp('^${b.label}, '));

  Future<void> toHome(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Pause').first);
    await pause(tester, 1200);
    await tester.tap(find.text('MENU'));
    await until(tester, find.textContaining('PLAY  ·  LEVEL'));
    await pause(tester, 1500);
  }

  Future<void> winToNext(WidgetTester tester, {required bool next}) async {
    await pause(tester, 1200);
    await solveLevel(tester, gapMs: 520);
    final popups = await celebrationsUntil(tester, find.text('NEXT LEVEL'));
    if (popups.isNotEmpty) step('popups $popups');
    await pause(tester, 1500);
    if (!next) return;
    await tester.tap(find.text('NEXT LEVEL'));
    await celebrationsUntil(tester, boardFinder());
  }

  Future<void> useBoosters(WidgetTester tester) async {
    for (final b in [BoosterType.undo, BoosterType.hint]) {
      if (tool(b).evaluate().isEmpty) {
        note('booster-${b.name}', 'not on the toolbar at this level');
        continue;
      }
      if (b == BoosterType.undo) {
        final campaign = containerOf(tester).read(campaignProvider).value!;
        await tapCell(
          tester,
          solutionTaps(campaign, playerOf(tester).active!).first,
        );
        await pause(tester, 500);
      }
      final before = playerOf(tester).inventory.count(b);
      await tester.tap(tool(b));
      await pause(tester, 1800);
      note(
        'booster-${b.name}',
        'count $before -> '
            '${playerOf(tester).inventory.count(b)}',
      );
    }
  }

  Future<void> retryOnce(WidgetTester tester) async {
    await runOutOfMoves(tester);
    await until(tester, find.text('RETRY'));
    await pause(tester, 1500);
    await tester.tap(find.text('RETRY'));
    for (var i = 0; i < 50 && find.text('RETRY').evaluate().isNotEmpty; i++) {
      await pause(tester, 200);
    }
    await until(tester, boardFinder(), limit: const Duration(seconds: 10));
    await pause(tester, 1500);
  }

  Future<void> spin(WidgetTester tester, {required bool first}) async {
    final entry = find.bySemanticsLabel(RegExp('^Power spin'));
    if (entry.evaluate().isEmpty) return note('spin', 'no entry on Home');
    await tester.tap(entry.first);
    await pause(tester, 2200);
    final free = find.text('SPIN  ·  FREE TODAY');
    if (first && free.evaluate().isNotEmpty) {
      await tester.tap(free);
      await pause(tester, 7000);
      await until(
        tester,
        find.text('COLLECT'),
        limit: const Duration(seconds: 12),
      );
      await tester.tap(find.text('COLLECT'));
      await pause(tester, 2500);
    }
    // COLLECT closes the spin screen itself; a back press on Home would
    // close the app (as on a phone), so only go back if it is still open.
    if (find.text('POWER SPIN').evaluate().isNotEmpty) {
      await tester.binding.handlePopRoute();
    }
    await pause(tester, 1800);
  }

  void logMemory(int round) {
    final cache = PaintingBinding.instance.imageCache;
    step(
      'mem round=$round rss=${ProcessInfo.currentRss ~/ (1 << 20)}MB '
      'images=${cache.currentSize} '
      'imageBytes=${cache.currentSizeBytes ~/ (1 << 20)}MB '
      'live=${cache.liveImageCount} pending=${cache.pendingImageCount}',
    );
  }

  testWidgets('scene stability', (tester) async {
    if (await qaSceneChoice('none') != 'stability') return;
    step('start stability');
    final profile = await ProdProfile.fresh(name);
    addTearDown(profile.dispose);
    await profile.seedSeen(
      seededAt(40, coins: 6000).copyWith(
        inventory: BoosterInventory({BoosterType.hint: 6, BoosterType.undo: 6}),
      ),
    );
    await launchScene(tester, profile);
    final container = containerOf(tester);
    final active = Stopwatch()..start();
    final rss = <int>[];
    var round = 0;
    while (active.elapsed < activeTarget) {
      round++;
      step('round $round active ${active.elapsed.inSeconds}s');
      final frames = FrameStats(warmUp: Duration.zero)..start();
      await playFromHome(tester);
      await winToNext(tester, next: true);
      await useBoosters(tester);
      if (round.isOdd) {
        await retryOnce(tester);
      }
      await winToNext(tester, next: true);
      await toHome(tester);
      await selectTab(tester, SigHubTab.store, 2500);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
      await pause(tester, 1500);
      await selectTab(tester, SigHubTab.home, 2000);
      await spin(tester, first: round == 1);
      container
          .read(themeModeControllerProvider.notifier)
          .select(round.isOdd ? ThemeMode.light : ThemeMode.dark);
      await pause(tester, 2000);
      final prefs = container.read(preferencesControllerProvider.notifier)
        ..setSound(false)
        ..setMusic(false);
      await pause(tester, 1500);
      prefs
        ..setSound(true)
        ..setMusic(true);
      await pause(tester, 1500);
      frames.stop();
      step('frames round$round ${frames.summary()}');
      logMemory(round);
      rss.add(ProcessInfo.currentRss);
      active.stop();
      step('bg stab$round');
      await pause(tester, 9000);
      active.start();
      await until(tester, find.textContaining('PLAY  ·  LEVEL'));
    }
    note('stability', '$round rounds, ${active.elapsed.inMinutes} min active');
    check('stability-rounds', round >= 3, '$round rounds');
    if (rss.length >= 3) {
      // Round 1 warms caches and shaders; growth is measured after it.
      final base = rss[1];
      final growth = (rss.last - base) / base;
      check(
        'rss-bounded',
        growth < 0.25,
        'RSS ${base ~/ (1 << 20)} -> ${rss.last ~/ (1 << 20)} MB '
            '(${(growth * 100).toStringAsFixed(1)} %) after round 2',
      );
    }
    step('end stability');
    await pause(tester, 1500);
    expectNoQaFailures();
  }, timeout: const Timeout(Duration(minutes: 40)));
}
