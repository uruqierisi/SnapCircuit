import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/game/feel/visual_quality.dart';

/// The current [VisualQuality] (Phase 18F, PERF-004). Fed by
/// [VisualQualityMonitor] from the engine's frame timings; screens read it
/// to drop steady decoration while the device misses its frame budget.
final visualQualityProvider =
    NotifierProvider<VisualQualityController, VisualQuality>(
      VisualQualityController.new,
    );

final class VisualQualityController extends Notifier<VisualQuality> {
  final QualityGovernor _governor = QualityGovernor();

  @override
  VisualQuality build() => VisualQuality.full;

  /// Records a batch of frames.
  void record(Iterable<FrameTiming> timings) {
    var next = state;
    for (final t in timings) {
      next = _governor.record(t.totalSpan.inMicroseconds);
    }
    if (next == state) return;
    // Diagnostics only: evidence logs show when decoration yielded.
    debugPrint('VISUAL QUALITY ${next.name}');
    state = next;
  }
}

/// Connects the engine's frame timings to [visualQualityProvider] for as
/// long as it is started.
final class VisualQualityMonitor {
  VisualQualityMonitor(this._controller);

  final VisualQualityController Function() _controller;
  bool _on = false;

  void _onTimings(List<FrameTiming> timings) => _controller().record(timings);

  void start() {
    if (_on) return;
    _on = true;
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  void stop() {
    if (!_on) return;
    _on = false;
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
  }
}
