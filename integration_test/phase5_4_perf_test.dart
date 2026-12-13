import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/design_lab/signature/sig_progress_preview.dart';
import 'package:snap_circuit/design_lab/signature/sig_scenes.dart';
import 'package:snap_circuit/design_lab/signature/sig_screen.dart';
import 'package:snap_circuit/design_lab/signature/sig_showcase.dart';
import 'package:snap_circuit/features/progression/sig_map.dart';
import 'package:snap_circuit/game/board/sig_board_game.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

/// Rendering cost of the refined Concept D (Phase 5.4) on the device it
/// runs on, with p50/p95/p99 of build, raster and total frame time. State
/// emulator or physical device when quoting. Run in profile mode:
/// `flutter drive --profile --driver=test_driver/integration_test.dart
/// --target=integration_test/phase5_4_perf_test.dart`.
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
    double pct(List<double> v, double p) => v[((v.length - 1) * p).round()];
    final total = t.map((f) => ms(f.totalSpan)).toList()..sort();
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
      'raster_max_ms': raster.last,
      'total_p50_ms': pct(total, .5),
      'total_p95_ms': pct(total, .95),
      'total_p99_ms': pct(total, .99),
      'over_16_7ms_pct': 100 * slow / t.length,
    };
  }

  Future<void> measure(
    WidgetTester tester,
    String key,
    Widget child, {
    Future<void> Function()? act,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        home: Scaffold(body: child),
      ),
    );
    await tester.pump(const Duration(milliseconds: 800));
    frames.clear();
    SchedulerBinding.instance.addTimingsCallback(collect);
    await act?.call();
    await tester.pump(const Duration(seconds: 3));
    await Future<void>.delayed(const Duration(seconds: 1));
    SchedulerBinding.instance.removeTimingsCallback(collect);
    final s = summarize(List.of(frames));
    report[key] = s;
    debugPrint('PERF $key: $s');
  }

  testWidgets('phase 5.4 refined Concept D rendering cost', (tester) async {
    final campaign = await CampaignLoader(rootBundle).load();
    final scenes = SigScenes(campaign);
    report['build_mode'] = kProfileMode ? 'profile' : 'debug';
    await measure(
      tester,
      'baseline_spinner',
      const Center(child: CircularProgressIndicator()),
    );
    for (final dark in [false, true]) {
      final p = dark ? SignaturePalette.darkMode : SignaturePalette.light;
      final theme = dark ? 'dark' : 'light';
      SigScreen screen(LabScene s) => SigScreen(
        palette: p,
        scene: s,
        tools: SigShowcase.tray(s.level.number),
      );
      await measure(
        tester,
        'concept_d_l100_idle_$theme',
        screen(scenes.start(100)),
      );
      await measure(
        tester,
        'concept_d_l64_powered_$theme',
        screen(scenes.start(64).afterSolutionTaps(-1)),
      );
      // Rapid play: one tap every 120 ms on a 7x7 board (turns, pulses
      // and energy changes overlapping).
      final rapid = scenes.start(100);
      await measure(
        tester,
        'concept_d_l100_rapid_taps_$theme',
        SigScreen(
          palette: p,
          scene: rapid,
          tools: SigShowcase.tray(100),
          interactive: true,
        ),
        act: () async {
          final r = tester.getRect(
            find.byWidgetPredicate((w) => w is GameWidget).first,
          );
          final l = SigBoardGame.layoutFor(rapid, r.width, r.height);
          final cells = rapid.solutionTaps().take(16);
          for (final c in cells) {
            await tester.tapAt(r.topLeft + l.tileRect(c).center);
            await tester.pump(const Duration(milliseconds: 120));
          }
        },
      );
      // The heaviest moment: the victory sequence with the result lift.
      await measure(
        tester,
        'concept_d_l100_victory_$theme',
        SigShowcase.screen(p, scenes.solved(100), overlay: SigOverlay.victory),
      );
      await measure(
        tester,
        'concept_d_map_$theme',
        SigLevelMap(palette: p, progress: SigProgressPreview.view),
        act: () async {
          for (var i = 0; i < 6; i++) {
            await tester.drag(
              find.byType(Scrollable).first,
              Offset(0, i.isEven ? 600 : -600),
            );
            await tester.pump(const Duration(milliseconds: 200));
          }
        },
      );
    }
    binding.reportData = report;
  });
}
