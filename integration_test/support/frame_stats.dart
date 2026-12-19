import 'package:flutter/scheduler.dart';

/// Collects the engine's real frame timings while a scene plays (Phase
/// 18C §14) and summarises them: build and raster time per frame (ms),
/// median, P95 and P99, and frames over the 16.7 ms budget. Profile
/// builds only give meaningful numbers; an emulator's are not a phone's.
final class FrameStats {
  final List<FrameTiming> _frames = [];

  void _add(List<FrameTiming> timings) => _frames.addAll(timings);

  void start() => SchedulerBinding.instance.addTimingsCallback(_add);

  void stop() => SchedulerBinding.instance.removeTimingsCallback(_add);

  static double _ms(Duration d) => d.inMicroseconds / 1000;

  static double _pct(List<double> sorted, double p) => sorted.isEmpty
      ? 0
      : sorted[((sorted.length - 1) * p).round().clamp(0, sorted.length - 1)];

  /// "frames=812 build med/p95/p99=2.1/4.0/6.3 raster=... over16=3".
  String summary() {
    final build = [for (final f in _frames) _ms(f.buildDuration)]..sort();
    final raster = [for (final f in _frames) _ms(f.rasterDuration)]..sort();
    final over = _frames
        .where(
          (f) => _ms(f.buildDuration) > 16.7 || _ms(f.rasterDuration) > 16.7,
        )
        .length;
    String row(List<double> v) =>
        [0.5, 0.95, 0.99].map((p) => _pct(v, p).toStringAsFixed(1)).join('/');
    return 'frames=${_frames.length} '
        'build_med/p95/p99=${row(build)} '
        'raster_med/p95/p99=${row(raster)} '
        'over16=$over';
  }
}
