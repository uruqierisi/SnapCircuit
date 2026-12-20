import 'dart:ui' show FramePhase;

import 'package:flutter/scheduler.dart';

/// Collects the engine's real frame timings while a scene plays (Phase
/// 18C §14) and summarises them: build, raster and total span per frame
/// (ms) at P50/P90/P95/P99/max, and frames over the 16.7 ms budget.
/// Phase 18D Part 2 adds P90, the total span and a steady-state row that
/// leaves out the first [warmUp] of the scene (first-use shader and image
/// decoding). Engine timings do not include GPU execution: on a GPU-bound
/// phone the presentation rate must come from SurfaceFlinger as well.
/// Profile builds only give meaningful numbers; an emulator's are not a
/// phone's.
final class FrameStats {
  FrameStats({this.warmUp = const Duration(seconds: 2)});

  /// Frames that start within this time of the first frame count as
  /// warm-up in the steady-state row.
  final Duration warmUp;

  final List<FrameTiming> _frames = [];

  void _add(List<FrameTiming> timings) => _frames.addAll(timings);

  void start() => SchedulerBinding.instance.addTimingsCallback(_add);

  void stop() => SchedulerBinding.instance.removeTimingsCallback(_add);

  static double _ms(Duration d) => d.inMicroseconds / 1000;

  static double _pct(List<double> sorted, double p) => sorted.isEmpty
      ? 0
      : sorted[((sorted.length - 1) * p).round().clamp(0, sorted.length - 1)];

  static const _budgetMs = 16.7;

  static String _row(Iterable<FrameTiming> frames, String label) {
    final list = frames.toList();
    List<double> sorted(Duration Function(FrameTiming) f) =>
        [for (final t in list) _ms(f(t))]..sort();
    String cols(List<double> v) => [
      0.5,
      0.9,
      0.95,
      0.99,
      1.0,
    ].map((p) => _pct(v, p).toStringAsFixed(1)).join('/');
    final over = list
        .where(
          (f) =>
              _ms(f.buildDuration) > _budgetMs ||
              _ms(f.rasterDuration) > _budgetMs,
        )
        .length;
    return '$label frames=${list.length} '
        'build_med/p90/p95/p99/max=${cols(sorted((t) => t.buildDuration))} '
        'raster_med/p90/p95/p99/max=${cols(sorted((t) => t.rasterDuration))} '
        'total_med/p90/p95/p99/max=${cols(sorted((t) => t.totalSpan))} '
        'over16=$over';
  }

  /// "frames=812 build_med/p90/p95/p99/max=... over16=3 | steady ...".
  String summary() {
    if (_frames.isEmpty) return 'frames=0';
    final first = _frames.first.timestampInMicroseconds(FramePhase.vsyncStart);
    final steady = _frames.where(
      (f) =>
          f.timestampInMicroseconds(FramePhase.vsyncStart) - first >=
          warmUp.inMicroseconds,
    );
    return '${_row(_frames, 'all')} | ${_row(steady, 'steady')}';
  }
}
