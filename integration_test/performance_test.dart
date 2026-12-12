import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:snap_circuit/app/theme/tokens/palette.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/gameplay/widgets/result_panels.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/services/storage/save_repository.dart';
import 'package:snap_circuit/services/storage/save_store.dart';

import '../test/helpers/pump_app.dart';
import 'support/device_support.dart';

/// On-device measurements (Phase 5). Numbers are printed with a `PERF`
/// prefix and reported through `reportData`; they describe the machine the
/// test ran on (state which: emulator or physical device) and are never
/// edited by hand.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  final report = <String, Object?>{};

  final frames = <FrameTiming>[];
  void collect(List<FrameTiming> t) => frames.addAll(t);

  Map<String, Object> summarize(List<FrameTiming> t) {
    if (t.isEmpty) return {'frames': 0};
    double ms(Duration d) => d.inMicroseconds / 1000;
    final build = t.map((f) => ms(f.buildDuration)).toList()..sort();
    final raster = t.map((f) => ms(f.rasterDuration)).toList()..sort();
    final total = t.map((f) => ms(f.totalSpan)).toList()..sort();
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
      'build_p90_ms': pct(build, .9),
      'build_p99_ms': pct(build, .99),
      'build_max_ms': build.last,
      'raster_p50_ms': pct(raster, .5),
      'raster_p90_ms': pct(raster, .9),
      'raster_p99_ms': pct(raster, .99),
      'raster_max_ms': raster.last,
      'total_span_p90_ms': pct(total, .9),
      'over_16_7ms_pct': 100 * slow / t.length,
    };
  }

  Future<Map<String, Object>> measure(Future<void> Function() body) async {
    frames.clear();
    SchedulerBinding.instance.addTimingsCallback(collect);
    await body();
    // Timings are batched; let the last batch arrive.
    await Future<void>.delayed(const Duration(seconds: 1));
    SchedulerBinding.instance.removeTimingsCallback(collect);
    return summarize(List.of(frames));
  }

  int rssMb() => ProcessInfo.currentRss ~/ (1024 * 1024);

  void record(String key, Object? value) {
    report[key] = value;
    debugPrint('PERF $key: $value');
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(DeviceSupport.gameFinder));

  testWidgets('performance: board sizes, channels, victory, transitions', (
    tester,
  ) async {
    record(
      'build_mode',
      kProfileMode ? 'profile' : (kReleaseMode ? 'release' : 'debug'),
    );
    record('rss_start_mb', rssMb());

    // 0. Baseline: one spinner, no game, the floor of this machine.
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: _Spinner()),
      ),
    );
    record(
      'baseline_spinner',
      await measure(() => Future<void>.delayed(const Duration(seconds: 3))),
    );

    // 1. Idle 7×7 board with live pulses.
    await DeviceSupport.seedAttempt(100);
    await DeviceSupport.launch(tester);
    record(
      'idle_7x7',
      await measure(() => Future<void>.delayed(const Duration(seconds: 3))),
    );

    // 2. Rapid taps: 4 taps a second across the board, each tap landing
    // mid-rotation of the previous ones (simultaneous effects).
    final cells = DeviceSupport.game(tester).tiles.entries
        .where((e) => !e.value.tile.locked && e.value.tile.type.period > 1)
        .map((e) => e.key)
        .toList();
    final movesBefore = DeviceSupport.game(tester).session!.movesUsed;
    var taps = 0;
    record(
      'rapid_taps_7x7',
      await measure(() async {
        for (var i = 0; i < 24; i++) {
          await DeviceSupport.tapTile(tester, cells[i % cells.length]);
          taps++;
          await tester.pump(const Duration(milliseconds: 120));
        }
        await tester.pump(const Duration(seconds: 1));
      }),
    );
    final session = DeviceSupport.game(tester).session!;
    record('rapid_taps_accepted', '${session.movesUsed - movesBefore}/$taps');
    expect(session.movesUsed - movesBefore, taps, reason: 'no lost taps');
    expect(session.movesUsed, lessThanOrEqualTo(session.moveBudget));
    for (final entry in DeviceSupport.game(tester).tiles.entries) {
      final t = entry.value;
      expect(t.isRotating, isFalse);
      expect(t.visualAngle, closeTo(t.targetAngle, 1e-6));
    }

    // 3. Backgrounding: the attempt is flushed and survives.
    final sw = Stopwatch()..start();
    binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await container(tester).read(playerControllerProvider.notifier).flush();
    record('background_flush_ms', sw.elapsedMilliseconds);
    binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pumpFrames(tester);
    final dir = await getApplicationSupportDirectory();
    final saved = await SaveRepository(
      FileSaveStore(dir),
      EconomyConfig.standard,
      () => DateTime.now().toUtc().millisecondsSinceEpoch,
    ).load(await DeviceSupport.campaign());
    expect(saved.state.active?.movesUsed, session.movesUsed);
    expect(DeviceSupport.game(tester).session!.movesUsed, session.movesUsed);

    // 4. Save latency on the real file system (atomic write + backup).
    final repo = SaveRepository(
      FileSaveStore(dir),
      EconomyConfig.standard,
      () => DateTime.now().toUtc().millisecondsSinceEpoch,
    );
    final player = saved.state;
    final samples = <int>[];
    for (var i = 0; i < 20; i++) {
      final s = Stopwatch()..start();
      await repo.save(player);
      samples.add(s.elapsedMicroseconds);
    }
    samples.sort();
    record('save_p50_ms', samples[10] / 1000);
    record('save_max_ms', samples.last / 1000);
    record('rss_after_7x7_mb', rssMb());

    // 5. Idle boards of other sizes (live pulses, idle device loops).
    for (final (n, key) in [(1, 'idle_3x3'), (50, 'idle_5x5')]) {
      await DeviceSupport.seedAttempt(n);
      await DeviceSupport.launch(tester);
      record(
        key,
        await measure(() => Future<void>.delayed(const Duration(seconds: 3))),
      );
    }

    // 6. Multi-channel solve: propagation on several channels, every device
    // activating together, then the full victory sequence (celebration,
    // staggered stars, coin flight).
    await DeviceSupport.seedAttempt(64);
    await DeviceSupport.launch(tester);
    final solve = await DeviceSupport.witnessTaps(tester);
    record(
      'multichannel_solve_and_victory',
      await measure(() async {
        for (final p in solve) {
          await DeviceSupport.tapTile(tester, p);
          await tester.pump(const Duration(milliseconds: 200));
        }
        await pumpFrames(tester, total: const Duration(seconds: 4));
      }),
    );
    expect(find.byKey(VictoryPanel.nextKey), findsOneWidget);

    // 7. Repeated level transitions through the real flow: solve, victory,
    // next level (levels 1→11).
    await DeviceSupport.seedAttempt(1);
    await DeviceSupport.launch(tester);
    final transitions = Stopwatch()..start();
    record(
      'transitions_10_levels',
      await measure(() async {
        for (var i = 0; i < 10; i++) {
          for (final p in await DeviceSupport.witnessTaps(tester)) {
            await DeviceSupport.tapTile(tester, p);
            await tester.pump(const Duration(milliseconds: 60));
          }
          for (var w = 0; w < 60; w++) {
            await tester.pump(const Duration(milliseconds: 50));
            if (find.byKey(VictoryPanel.nextKey).evaluate().isNotEmpty) break;
          }
          await tester.tap(find.byKey(VictoryPanel.nextKey));
          await pumpFrames(tester, total: const Duration(milliseconds: 800));
        }
      }),
    );
    record('transitions_wall_s', transitions.elapsedMilliseconds / 1000);
    final level = DeviceSupport.game(tester).session!.levelId;
    record('level_after_transitions', level);
    record('rss_end_mb', rssMb());
    record('rss_max_mb', ProcessInfo.maxRss ~/ (1024 * 1024));

    binding.reportData = report;
  });
}

/// A minimal always-animating widget for the baseline.
class _Spinner extends StatefulWidget {
  const _Spinner();

  @override
  State<_Spinner> createState() => _SpinnerState();
}

class _SpinnerState extends State<_Spinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
    turns: _c,
    child: const SizedBox.square(
      dimension: 40,
      child: ColoredBox(color: Palette.electricBlue),
    ),
  );
}
