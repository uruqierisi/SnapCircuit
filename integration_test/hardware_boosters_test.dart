import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/game/boosters/booster_planner.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/solver/circuit_solver.dart';
import 'package:snap_circuit/shared/signature/booster_label.dart';

import 'support/prod_support.dart';

/// All five boosters on real hardware, through the production UI, the real
/// solver isolate and the real save, on an isolated profile. Each use is
/// checked for its rule (charge, moves, board change) and timed. Run with
/// `--profile` for frame timings (D-057 flags on a personal phone).
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const config = EconomyConfig.standard;
  final report = <String, Object?>{};
  final frames = <FrameTiming>[];
  void collect(List<FrameTiming> t) => frames.addAll(t);

  Future<void> wait(WidgetTester tester, int ms) async {
    await Future<void>.delayed(Duration(milliseconds: ms));
    await tester.pump();
  }

  Finder tool(BoosterType b) => find.bySemanticsLabel(RegExp('^${b.label}, '));

  Future<void> timed(
    WidgetTester tester,
    String key,
    Future<void> Function() act,
  ) async {
    frames.clear();
    SchedulerBinding.instance.addTimingsCallback(collect);
    final clock = Stopwatch()..start();
    await act();
    clock.stop();
    await wait(tester, 800);
    await Future<void>.delayed(const Duration(seconds: 1));
    SchedulerBinding.instance.removeTimingsCallback(collect);
    final raster = frames.map((f) => f.rasterDuration.inMicroseconds).toList()
      ..sort();
    final build = frames.map((f) => f.buildDuration.inMicroseconds).toList()
      ..sort();
    double p(List<int> v, double q) =>
        v.isEmpty ? 0 : v[((v.length - 1) * q).round()] / 1000;
    report[key] = {
      'action_ms': clock.elapsedMilliseconds,
      'frames': frames.length,
      'build_p95_ms': p(build, .95),
      'raster_p95_ms': p(raster, .95),
      'raster_max_ms': p(raster, 1),
    };
    debugPrint('BOOSTER $key: ${report[key]}');
  }

  testWidgets('all five boosters on hardware', (tester) async {
    final profile = await ProdProfile.fresh('boosters');
    addTearDown(profile.dispose);
    final campaign = profile.campaign;
    const level = 45;
    final fresh = PlayerState.initial(
      config,
      nowMs: DateTime.now().toUtc().millisecondsSinceEpoch,
    );
    await profile.seedSeen(
      PlayerState(
        progress: ProgressState(
          unlockedLevel: level,
          bestStars: {
            for (var n = 1; n < level; n++) campaign.byNumber(n)!.id: 2,
          },
        ),
        wallet: fresh.wallet,
        lives: fresh.lives,
      ),
    );
    report['build_mode'] = kProfileMode ? 'profile' : 'debug';
    await profile.launch(tester);
    await until(tester, find.byType(SigHomeScreen));
    await wait(tester, 1200);
    await tester.tap(find.textContaining('PLAY  ·  LEVEL $level'));
    await until(tester, boardFinder());
    await wait(tester, 1000);
    final start = playerOf(tester).wallet.balance;

    // Undo: free from the allowance, refunds the move.
    final first = solutionTaps(campaign, playerOf(tester).active!).first;
    await tapCell(tester, first);
    await wait(tester, 400);
    expect(playerOf(tester).active!.movesUsed, 1);
    await timed(tester, 'undo', () async {
      await tester.tap(tool(BoosterType.undo));
      await wait(tester, 400);
    });
    expect(playerOf(tester).active!.movesUsed, 0);
    expect(playerOf(tester).wallet.balance, start);

    // Hint: the solver isolate picks a wrong tile; charged once.
    await timed(tester, 'hint', () async {
      await tester.tap(tool(BoosterType.hint));
      for (var i = 0; i < 40 && boardOf(tester).guide == null; i++) {
        await wait(tester, 100);
      }
    });
    expect(boardOf(tester).guide, isNotNull);
    expect(
      playerOf(tester).wallet.balance,
      start - config.boosterCost(BoosterType.hint),
    );

    // Hammer: snap one wrong tile, no move spent.
    final s = playerOf(tester).active!;
    final witness = campaign.byId(s.levelId)!.solution.board;
    final target = BoosterPlanner.targetFor(
      s.puzzle,
      witness: witness,
      solved: CircuitSolver.solve(
        s.puzzle,
        limits: BoosterPlanner.interactiveLimits,
      ),
    )!;
    final wrong = BoosterPlanner.hammerTargets(s.puzzle.board, target);
    await timed(tester, 'hammer', () async {
      await tester.tap(tool(BoosterType.hammer));
      for (var i = 0; i < 40; i++) {
        if (find
            .bySemanticsLabel(RegExp('^Hammer, selected'))
            .evaluate()
            .isNotEmpty) {
          break;
        }
        await wait(tester, 100);
      }
      await tapCell(tester, wrong.keys.first);
      await wait(tester, 900);
    });
    expect(
      playerOf(tester).active!.puzzle.board.tileAt(wrong.keys.first),
      wrong.values.first,
    );
    expect(playerOf(tester).active!.movesUsed, 0);
    final afterHammer =
        start -
        config.boosterCost(BoosterType.hint) -
        config.boosterCost(BoosterType.hammer);
    expect(playerOf(tester).wallet.balance, afterHammer);

    // Free Turn: the next turn costs no move.
    await timed(tester, 'free_turn', () async {
      await tester.tap(tool(BoosterType.freeTurn));
      await wait(tester, 300);
      final cell = solutionTaps(campaign, playerOf(tester).active!).first;
      await tapCell(tester, cell);
      await wait(tester, 500);
    });
    expect(playerOf(tester).active!.movesUsed, 0);
    expect(
      playerOf(tester).wallet.balance,
      afterHammer - config.boosterCost(BoosterType.freeTurn),
    );

    // Shuffle: free once, keeps the moves, changes the board.
    final before = playerOf(tester).active!;
    await timed(tester, 'shuffle', () async {
      await tester.tap(tool(BoosterType.shuffle));
      await wait(tester, 900);
    });
    final after = playerOf(tester).active!;
    expect(after.puzzle.board, isNot(before.puzzle.board));
    expect(after.movesUsed, before.movesUsed);
    expect(after.shufflesUsed, 1);

    report['coins_spent'] = start - playerOf(tester).wallet.balance;
    binding.reportData = report;
    await tester.pumpWidget(const SizedBox.shrink());
    await profile.dispose();
  });
}
