import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_screen.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/features/progression/sig_progress_screens.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_failure.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';

import 'support/prod_support.dart';

/// Phase 5.5 rendering cost of the production app (not the lab), with
/// p50/p95/p99 of build, raster and total frame time per scenario. Run in
/// profile mode and state the device when quoting:
/// `flutter drive --profile --driver=test_driver/integration_test.dart
/// --target=integration_test/phase5_5_perf_test.dart`.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  final report = <String, Object?>{};
  final frames = <FrameTiming>[];
  void collect(List<FrameTiming> t) => frames.addAll(t);

  Map<String, Object> summarize(List<FrameTiming> t) {
    if (t.isEmpty) return {'frames': 0};
    double ms(Duration d) => d.inMicroseconds / 1000;
    List<double> sorted(Duration Function(FrameTiming) f) =>
        t.map((x) => ms(f(x))).toList()..sort();
    final build = sorted((f) => f.buildDuration);
    final raster = sorted((f) => f.rasterDuration);
    final total = sorted((f) => f.totalSpan);
    double pct(List<double> v, double p) => v[((v.length - 1) * p).round()];
    const budget = 1000 / 60;
    final slow = t
        .where(
          (f) => ms(f.buildDuration) > budget || ms(f.rasterDuration) > budget,
        )
        .length;
    return {
      'frames': t.length,
      'build_p50_ms': pct(build, .5),
      'build_p95_ms': pct(build, .95),
      'build_p99_ms': pct(build, .99),
      'raster_p50_ms': pct(raster, .5),
      'raster_p95_ms': pct(raster, .95),
      'raster_p99_ms': pct(raster, .99),
      'total_p50_ms': pct(total, .5),
      'total_p95_ms': pct(total, .95),
      'total_p99_ms': pct(total, .99),
      'over_16_7ms_pct': 100 * slow / t.length,
    };
  }

  Future<void> wait(WidgetTester tester, int ms) async {
    await Future<void>.delayed(Duration(milliseconds: ms));
    await tester.pump();
  }

  Future<void> measure(
    WidgetTester tester,
    String key,
    Future<void> Function() act, {
    int settleMs = 1500,
  }) async {
    frames.clear();
    SchedulerBinding.instance.addTimingsCallback(collect);
    await act();
    await wait(tester, settleMs);
    // Timings arrive in batches; give the last one time to land.
    await Future<void>.delayed(const Duration(seconds: 1));
    SchedulerBinding.instance.removeTimingsCallback(collect);
    final s = summarize(List.of(frames));
    report[key] = s;
    debugPrint('PERF $key: $s');
  }

  Future<void> open(WidgetTester tester, int level) async {
    final home = tester.element(find.byType(SigHomeScreen));
    unawaited(
      Navigator.of(home).push(
        MaterialPageRoute<void>(
          builder: (_) => SigGameplayScreen(level: level),
        ),
      ),
    );
    for (var i = 0; i < 60 && boardFinder().evaluate().isEmpty; i++) {
      await wait(tester, 50);
    }
    await wait(tester, 800);
  }

  Future<void> leaveToMenu(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Pause'));
    await wait(tester, 400);
    await tester.tap(find.text('MENU'));
    await wait(tester, 900);
  }

  int multichannelLevel(Campaign c) => c.levels
      .firstWhere(
        (l) => {for (final s in l.puzzle.sources) s.channel}.length > 1,
      )
      .number;

  testWidgets('phase 5.5 production rendering cost', (tester) async {
    final profile = await ProdProfile.fresh('perf');
    addTearDown(profile.dispose);
    final campaign = profile.campaign;
    final fresh = PlayerState.initial(
      EconomyConfig.standard,
      nowMs: DateTime.now().toUtc().millisecondsSinceEpoch,
    );
    await profile.seed(
      PlayerState(
        progress: ProgressState(
          unlockedLevel: 100,
          bestStars: {
            for (var n = 1; n < 100; n++) campaign.byNumber(n)!.id: 1,
          },
        ),
        wallet: fresh.wallet,
        lives: fresh.lives,
      ),
    );
    report['build_mode'] = kProfileMode ? 'profile' : 'debug';
    final mc = multichannelLevel(campaign);
    report['multichannel_level'] = mc;
    final view = PlatformDispatcher.instance.views.first;
    report['screen_px'] =
        '${view.physicalSize.width.round()}x'
        '${view.physicalSize.height.round()} @${view.devicePixelRatio}';

    await profile.launch(tester);
    await until(tester, find.byType(SigHomeScreen));
    await wait(tester, 1200);
    await measure(tester, 'menu_idle', () => wait(tester, 3000));

    // Idle boards: small, 7×7, multichannel.
    for (final (key, n) in [
      ('board_small_l1_idle', 1),
      ('board_7x7_l100_idle', 100),
      ('board_multichannel_l${mc}_idle', mc),
    ]) {
      await open(tester, n);
      await measure(tester, key, () => wait(tester, 3000));
      await leaveToMenu(tester);
    }

    // Rapid taps on the 7×7 board: one every 120 ms, overlapping turns.
    await open(tester, 100);
    await measure(tester, 'rapid_taps_7x7_l100', () async {
      final s = playerOf(tester).active!;
      for (final c in solutionTaps(campaign, s).take(16)) {
        await tapCell(tester, c);
        await wait(tester, 120);
      }
    });
    await leaveToMenu(tester);

    // Victory sequence (level 1), then the transition to level 2.
    await open(tester, 1);
    await measure(tester, 'victory_l1', () async {
      for (final c in solutionTaps(campaign, playerOf(tester).active!)) {
        await tapCell(tester, c);
        await wait(tester, 200);
      }
      await until(tester, find.byType(SigVictory));
    }, settleMs: 3500);
    await measure(tester, 'level_transition_next', () async {
      await tester.tap(find.text('NEXT LEVEL'));
      await wait(tester, 600);
    });

    // Repeated retry on level 2: out of moves, retry, twice.
    await measure(tester, 'repeated_retry_l2', () async {
      for (var round = 0; round < 2; round++) {
        final s = playerOf(tester).active!;
        final idle = idleCell(campaign, s);
        for (var i = 0; i < s.moveBudget; i++) {
          await tapCell(tester, idle);
          await wait(tester, 150);
        }
        await until(tester, find.byType(SigFailure));
        await wait(tester, 600);
        await tester.tap(find.text('RETRY'));
        await wait(tester, 2200);
      }
    });
    await leaveToMenu(tester);

    // Map scroll.
    await tester.tap(find.bySemanticsLabel('LEVELS tab'));
    await wait(tester, 1200);
    expect(find.byType(SigMapScreen), findsOneWidget);
    await measure(tester, 'map_scroll', () async {
      for (var i = 0; i < 6; i++) {
        await tester.fling(
          find.byType(Scrollable).first,
          Offset(0, i.isEven ? -900 : 900),
          2500,
        );
        await wait(tester, 700);
      }
    });

    // Attribution: the same rapid taps with sound and haptics off, to
    // separate audio cost from rendering cost.
    await tester.pumpWidget(const SizedBox.shrink());
    await profile.launch(tester, feedback: const SigFeedbackSilent());
    await until(tester, find.byType(SigHomeScreen));
    await wait(tester, 1200);
    await open(tester, 100);
    await measure(tester, 'rapid_taps_7x7_l100_no_audio', () async {
      final s = playerOf(tester).active!;
      for (final c in solutionTaps(campaign, s).take(16)) {
        await tapCell(tester, c);
        await wait(tester, 120);
      }
    });

    binding.reportData = report;
    await tester.pumpWidget(const SizedBox.shrink());
    await profile.dispose();
  });
}
