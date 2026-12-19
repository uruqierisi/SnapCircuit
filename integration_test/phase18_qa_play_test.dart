import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/app/shell/hub_tab.dart';
import 'package:snap_circuit/game/boosters/booster_inventory.dart';
import 'package:snap_circuit/game/boosters/booster_planner.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/progression/player_boosters.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/game/solver/circuit_solver.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/shared/signature/booster_label.dart';
import 'package:snap_circuit/shared/signature/sig_failure.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';
import 'package:snap_circuit/shared/signature/sig_victory_ohmi.dart';

import 'support/prod_support.dart';
import 'support/qa_support.dart';
import 'support/scene_support.dart';

/// Phase 18 final emulator QA, play flows (owner brief 2026-12-17): the
/// production app on an isolated profile (D-057), real taps, every
/// result checked against the save. One scene per run:
/// `--dart-define=SCENE=<name>` and `THEME=dark`; recorded from the host
/// with `adb screenrecord`.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const scene = String.fromEnvironment('SCENE', defaultValue: 'nav');
  const config = EconomyConfig.standard;

  void qaScene(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets('qa $name', (tester) async {
        if (await qaSceneChoice(scene) != name) return;
        step('start $name');
        await body(tester);
        step('end $name');
        await pause(tester, 1500);
        expectNoQaFailures();
      }, timeout: const Timeout(Duration(minutes: 12)));

  Future<ProdProfile> open(
    WidgetTester tester,
    String name,
    PlayerState s,
  ) async {
    final profile = await ProdProfile.fresh('qa_$name');
    addTearDown(profile.dispose);
    await profile.seedSeen(s);
    await launchScene(tester, profile);
    return profile;
  }

  // The booster tray behind the panel has its own UNDO label.
  Finder inPanel(Finder f) =>
      find.descendant(of: find.byType(SigFailure), matching: f);

  Finder tool(BoosterType b) => find.bySemanticsLabel(RegExp('^${b.label}, '));

  qaScene('nav', (tester) async {
    final profile = await open(tester, 'nav', seededAt(140));
    final view = ProgressView.of(playerOf(tester).progress, profile.campaign);
    step('home');
    check(
      'home.play',
      find.textContaining('LEVEL 140').evaluate().isNotEmpty,
      'Home offers level 140',
    );
    await shot(tester, 'nav_home');
    await tester.tap(find.bySemanticsLabel('Ohmi, your lab robot'));
    await pause(tester, 2500);
    step('levels');
    await selectTab(tester, SigHubTab.levels, 3000);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 500));
    await pause(tester, 2500);
    step('devices');
    await selectTab(tester, SigHubTab.devices, 3000);
    final label = '${view.revealedDevices} / ${view.collectableDevices}';
    check(
      'collection.count',
      find.text(label).evaluate().isNotEmpty,
      'Devices screen shows "$label", as in the save',
    );
    await shot(tester, 'nav_devices');
    await tester.tap(find.bySemanticsLabel(RegExp(r', unlocked')).first);
    await pause(tester, 3000);
    await tester.tap(find.bySemanticsLabel('Back'));
    await pause(tester, 1500);
    step('store');
    await selectTab(tester, SigHubTab.store, 3000);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
    await pause(tester, 2000);
    step('profile');
    await selectTab(tester, SigHubTab.home, 2000);
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == 'Profile',
      ),
    );
    await pause(tester, 3000);
    check(
      'profile.stars',
      find.textContaining('${view.totalStars}').evaluate().isNotEmpty,
      'profile shows ${view.totalStars} stars from the save',
    );
    await shot(tester, 'nav_profile');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await pause(tester, 2500);
    // The header has scrolled away: the system Back, as on a phone.
    await tester.binding.handlePopRoute();
    await pause(tester, 2000);
    check('nav.exceptions', tester.takeException() == null, 'no exception');
  });

  qaScene('victories', (tester) async {
    await open(tester, 'victories', seededAt(267));
    await playFromHome(tester);
    // Levels past 100 live in segments the app loads on demand.
    final campaign = containerOf(tester).read(campaignProvider).value!;
    var last = '';
    for (var i = 0; i < 3; i++) {
      final before = playerOf(tester);
      final s = before.active!;
      last = s.levelId;
      final level = containerOf(tester)
          .read(campaignProvider)
          .value!
          .byId(s.levelId)!;
      final id = 'win.L${level.number}';
      final start = boardShare(tester);
      final taps = solutionTaps(campaign, s);
      for (final (k, cell) in taps.indexed) {
        await tapCell(tester, cell);
        await pause(tester, 360);
        if (k == taps.length ~/ 2) {
          note(
            '$id.board.during',
            'board ${(100 * boardShare(tester)).round()} % of width',
          );
        }
      }
      await until(
        tester,
        find.byType(SigVictory),
        limit: const Duration(seconds: 8),
      );
      await pause(tester, 3200);
      await shot(tester, 'victory_L${level.number}');
      final after = playerOf(tester);
      final stars = level.stars.starsFor(taps.length);
      final best = before.progress.starsFor(level.id);
      final coins = config.winReward(stars: stars, previousBest: best);
      final v = tester.widget<SigVictory>(find.byType(SigVictory));
      check(
        '$id.moves',
        v.movesUsed == taps.length &&
            find.text('${taps.length} / ${s.moveBudget}').evaluate().isNotEmpty,
        'shows ${taps.length} / ${s.moveBudget}, the moves actually used',
      );
      check(
        '$id.stars',
        after.progress.starsFor(level.id) == (stars > best ? stars : best),
        '$stars stars for ${taps.length} moves (best was $best)',
      );
      check(
        '$id.coins',
        after.wallet.balance - before.wallet.balance == coins &&
            v.reward == coins,
        '+$coins coins credited (${before.wallet.balance} → ${after.wallet.balance})',
      );
      check(
        '$id.devices',
        v.goals.every((g) => g.powered) && v.goals.isNotEmpty,
        '${v.goals.length} of ${v.goals.length} devices powered',
      );
      note('$id.prestige', v.prestige.name);
      final board = boardOnScreen(tester);
      final ohmi = tester.getRect(find.byType(SigVictoryOhmi));
      // The mascot art spans the middle two thirds of its box.
      final body = Rect.fromLTRB(
        ohmi.left + ohmi.width / 6,
        ohmi.top,
        ohmi.right - ohmi.width / 6,
        ohmi.bottom,
      );
      note(
        '$id.board',
        'before ${(100 * start).round()} %, at victory '
            '${(100 * boardShare(tester)).round()} % of width',
      );
      note(
        '$id.ohmi',
        'Ohmi body ${body.top.round()}–${body.bottom.round()} '
            'dp, board bottom ${board.bottom.round()} dp, overlap '
            '${body.overlaps(board) ? body.intersect(board).height.round() : 0} dp',
      );
      if (i == 2) break;
      await waitThroughCelebrations(tester, find.text('NEXT LEVEL'));
      await tester.tap(find.text('NEXT LEVEL'));
      await until(tester, boardFinder(), limit: const Duration(seconds: 10));
      await pause(tester, 1500);
      final next = playerOf(tester).active!;
      check(
        '$id.next',
        campaign.byId(next.levelId)?.number == level.number + 1 ||
            containerOf(tester)
                    .read(campaignProvider)
                    .value!
                    .byId(next.levelId)!
                    .number ==
                level.number + 1,
        'NEXT LEVEL opens level ${level.number + 1}',
      );
      note(
        '$id.board.after',
        'next board ${(100 * boardShare(tester)).round()} % of width',
      );
    }
    // The last win is settled (no attempt is active): Replay starts it
    // again from the victory screen.
    step('replay');
    await tester.tap(find.bySemanticsLabel('Replay'));
    await until(tester, boardFinder(), limit: const Duration(seconds: 10));
    await pause(tester, 2500);
    final replay = playerOf(tester).active;
    check(
      'win.replay',
      replay != null && replay.levelId == last && replay.movesUsed == 0,
      'Replay restarts the same level with 0 moves used',
    );
  });

  qaScene('failure', (tester) async {
    await open(tester, 'failure', seededAt(140));
    await playFromHome(tester);
    Future<void> failed() =>
        until(tester, find.text('RETRY'), limit: const Duration(seconds: 8));
    await runOutOfMoves(tester);
    await failed();
    await pause(tester, 2500);
    await shot(tester, 'failure_panel');
    var p = playerOf(tester);
    final (done, total) = poweredOf(p.active!);
    check(
      'fail.devices',
      find.text('$done of $total devices powered').evaluate().isNotEmpty,
      '"$done of $total devices powered" matches the board analysis',
    );
    final f = tester.widget<SigFailure>(find.byType(SigFailure));
    check(
      'fail.hearts',
      f.lives == p.lives.count &&
          f.lives == 5 &&
          find
              .text('Retry uses 1 life  ·  4 of 5 left afterwards')
              .evaluate()
              .isNotEmpty,
      '5 hearts now, "4 of 5 left afterwards"',
    );

    step('undo');
    final budget = p.active!.moveBudget;
    await tester.tap(inPanel(find.text('UNDO')));
    await pause(tester, 1800);
    p = playerOf(tester);
    check(
      'fail.undo',
      p.active!.movesUsed == budget - 1 &&
          find.text('RETRY').evaluate().isEmpty,
      'Undo gives back one move (${p.active!.movesUsed} / $budget) and closes the panel',
    );
    await runOutOfMoves(tester);
    await failed();
    await pause(tester, 1500);

    step('free turn');
    final campaign = containerOf(tester).read(campaignProvider).value!;
    final access = playerOf(tester)
        .access(BoosterType.freeTurn, campaign, config);
    final coins0 = playerOf(tester).wallet.balance;
    await tester.tap(inPanel(find.text('FREE TURN')));
    await pause(tester, 1500);
    final used = playerOf(tester).active!.movesUsed;
    await tapCell(tester, idleCell(campaign, playerOf(tester).active!));
    await pause(tester, 1200);
    final cost = access is BoosterForCoins
        ? config.boosterCost(BoosterType.freeTurn)
        : 0;
    check(
      'fail.free_turn',
      playerOf(tester).active!.movesUsed == used &&
          playerOf(tester).wallet.balance == coins0 - cost,
      'the next turn cost no move; ${access.runtimeType} charged $cost coins',
    );
    await failed();
    await pause(tester, 1500);

    step('+5 moves');
    final coins1 = playerOf(tester).wallet.balance;
    await tester.tap(
      inPanel(
        find.text(
          '+${config.extraMovesCount} MOVES · ${config.extraMovesCost}',
        ),
      ),
    );
    await pause(tester, 1500);
    p = playerOf(tester);
    check(
      'fail.extra_moves',
      p.wallet.balance == coins1 - config.extraMovesCost &&
          p.active!.moveBudget == budget + config.extraMovesCount,
      '−${config.extraMovesCost} coins ($coins1 → ${p.wallet.balance}), budget $budget → ${p.active!.moveBudget}',
    );
    await runOutOfMoves(tester);
    await failed();
    await pause(tester, 2000);

    step('retry');
    final attempt = playerOf(tester).active!;
    await tester.tap(find.text('RETRY'));
    await pause(tester, 4500);
    p = playerOf(tester);
    check(
      'fail.retry',
      p.lives.count == 4 &&
          p.active!.movesUsed == 0 &&
          p.active!.levelId == attempt.levelId,
      'Retry spent exactly one life (5 → ${p.lives.count}) and restarted',
    );
  });

  qaScene('lives', (tester) async {
    // One life, the regeneration timer just started (3 min per life).
    final anchor = DateTime.now().toUtc().millisecondsSinceEpoch;
    await open(
      tester,
      'lives',
      seededAt(140)
          .copyWith(lives: LivesState(count: 1, regenAnchorMs: anchor)),
    );
    check('lives.start', playerOf(tester).lives.count == 1, '1 life at start');
    await playFromHome(tester);
    await runOutOfMoves(tester);
    await until(tester, find.text('RETRY'), limit: const Duration(seconds: 8));
    await pause(tester, 2000);
    await shot(tester, 'failure_last_life');
    check(
      'lives.last',
      find
          .text('Retry uses your last life  ·  then wait for a refill')
          .evaluate()
          .isNotEmpty,
      'the panel says Retry spends the last life and leads to a wait',
    );
    await tester.tap(find.text('RETRY'));
    await until(
      tester,
      find.text('OUT OF LIVES'),
      limit: const Duration(seconds: 8),
    );
    await pause(tester, 1500);
    await shot(tester, 'out_of_lives');
    check(
      'lives.zero',
      playerOf(tester).lives.count == 0 &&
          find.text('NEXT LIFE IN').evaluate().isNotEmpty,
      'Retry spent the last life; OUT OF LIVES counts down to the next',
    );
    // The screen derives lives from the clock each tick; the stored player
    // catches up at the next commit (PLAY). So time what the player sees:
    // the PLAY button appearing.
    final clock = Stopwatch()..start();
    while (find.text('PLAY').evaluate().isEmpty &&
        clock.elapsed.inSeconds < 220) {
      await pause(tester, 500);
    }
    final regen = DateTime.now().toUtc().millisecondsSinceEpoch - anchor;
    await shot(tester, 'life_restored');
    check(
      'lives.regen',
      find.text('PLAY').evaluate().isNotEmpty &&
          regen >= 179000 &&
          regen <= 182000,
      'a life came back ${(regen / 1000).toStringAsFixed(1)} s after the '
          'timer started (rule: 180 s)',
    );
    await tester.tap(find.text('PLAY'));
    await until(tester, boardFinder(), limit: const Duration(seconds: 8));
    await pause(tester, 2000);
    check(
      'lives.play',
      playerOf(tester).active != null && playerOf(tester).lives.count == 1,
      'PLAY starts the level again; the saved player now has the life',
    );
  });

  qaScene('boosters', (tester) async {
    final profile = await open(
      tester,
      'boosters',
      seededAt(45).copyWith(
        inventory: BoosterInventory({
          BoosterType.hint: 1,
          BoosterType.hammer: 1,
          BoosterType.freeTurn: 1,
        }),
      ),
    );
    await playFromHome(tester);
    final campaign = containerOf(tester).read(campaignProvider).value!;

    Future<void> use(
      BoosterType b,
      Future<void> Function() act,
      bool Function() rule,
      String what,
    ) async {
      step(b.name);
      final p0 = playerOf(tester);
      final access = p0.access(b, campaign, config);
      await act();
      final p1 = playerOf(tester);
      final coins = p0.wallet.balance - p1.wallet.balance;
      final stock = p0.inventory.count(b) - p1.inventory.count(b);
      final paid = switch (access) {
        BoosterFree() => coins == 0 && stock == 0,
        BoosterOwned() => coins == 0 && stock == 1,
        BoosterForCoins() => coins == config.boosterCost(b) && stock == 0,
        BoosterLocked() => false,
      };
      check(
        'booster.${b.name}',
        paid && rule(),
        '${access.runtimeType}: −$coins coins, −$stock owned; $what',
      );
    }

    await tapCell(tester, solutionTaps(campaign, playerOf(tester).active!)[0]);
    await pause(tester, 900);
    await use(
      BoosterType.undo,
      () async {
        await tester.tap(tool(BoosterType.undo));
        await pause(tester, 1800);
      },
      () => playerOf(tester).active!.movesUsed == 0,
      'move refunded',
    );

    await use(
      BoosterType.hint,
      () async {
        await tester.tap(tool(BoosterType.hint));
        for (var i = 0; i < 40 && boardOf(tester).guide == null; i++) {
          await pause(tester, 100);
        }
        await shot(tester, 'booster_hint');
      },
      () => boardOf(tester).guide != null,
      'a hint is shown',
    );

    final s = playerOf(tester).active!;
    final target = BoosterPlanner.targetFor(
      s.puzzle,
      witness: campaign.byId(s.levelId)!.solution.board,
      solved: CircuitSolver.solve(
        s.puzzle,
        limits: BoosterPlanner.interactiveLimits,
      ),
    )!;
    final wrong = BoosterPlanner.hammerTargets(s.puzzle.board, target);
    await use(
      BoosterType.hammer,
      () async {
        await tester.tap(tool(BoosterType.hammer));
        await pause(tester, 1500);
        check(
          'booster.hammer.targeting',
          find
              .bySemanticsLabel(RegExp('^Hammer, selected'))
              .evaluate()
              .isNotEmpty,
          'Hammer waits for a tile (selected, tap to cancel)',
        );
        await shot(tester, 'booster_hammer_targeting');
        await tapCell(tester, wrong.keys.first);
        await pause(tester, 2500);
      },
      () =>
          playerOf(tester).active!.puzzle.board.tileAt(wrong.keys.first) ==
              wrong.values.first &&
          playerOf(tester).active!.movesUsed == 0,
      'the tile snapped, no move spent',
    );

    final moves = playerOf(tester).active!.movesUsed;
    await use(
      BoosterType.freeTurn,
      () async {
        await tester.tap(tool(BoosterType.freeTurn));
        await pause(tester, 1200);
        await tapCell(
          tester,
          solutionTaps(campaign, playerOf(tester).active!)[0],
        );
        await pause(tester, 2000);
      },
      () => playerOf(tester).active!.movesUsed == moves,
      'the turn cost no move',
    );

    final board = playerOf(tester).active!.puzzle.board;
    await use(
      BoosterType.shuffle,
      () async {
        await tester.tap(tool(BoosterType.shuffle));
        await pause(tester, 3000);
      },
      () => playerOf(tester).active!.puzzle.board != board,
      'the board changed',
    );

    // Now bought with coins: the owned hint is spent.
    await use(
      BoosterType.hint,
      () async {
        await tester.tap(tool(BoosterType.hint));
        await pause(tester, 3000);
      },
      () => true,
      'second hint',
    );
    check(
      'booster.disabled.shuffle',
      find
          .bySemanticsLabel(RegExp(r'^Shuffle, (\d+ coins|not usable now)'))
          .evaluate()
          .isNotEmpty,
      'after the free shuffle, Shuffle costs coins',
    );

    final saved = (await profile.saves.load(campaign)).state;
    final live = playerOf(tester);
    check(
      'booster.saved',
      saved.wallet.balance == live.wallet.balance &&
          saved.inventory == live.inventory,
      'the save on disk has the same coins (${saved.wallet.balance}) and inventory',
    );
  });

  qaScene('boosters_locked', (tester) async {
    final poor = await ProdProfile.fresh('qa_boosters_poor');
    addTearDown(poor.dispose);
    await poor.seedSeen(seededAt(13, coins: 0));
    await launchScene(tester, poor);
    await playFromHome(tester);
    check(
      'booster.locked',
      find
          .bySemanticsLabel('Shuffle, locked until level 15')
          .evaluate()
          .isNotEmpty,
      'Shuffle is locked before level 15',
    );
    check(
      'booster.unaffordable',
      find
          .bySemanticsLabel(RegExp(r'^Hint, \d+ coins, not enough coins'))
          .evaluate()
          .isNotEmpty,
      'with 0 coins Hint says not enough coins',
    );
    final before = playerOf(tester);
    await tester.tap(tool(BoosterType.hint));
    await pause(tester, 2500);
    check(
      'booster.unaffordable.tap',
      playerOf(tester).wallet.balance == 0 &&
          boardOf(tester).guide == null &&
          playerOf(tester).active!.movesUsed == before.active!.movesUsed,
      'tapping it changes nothing',
    );
  });
}
