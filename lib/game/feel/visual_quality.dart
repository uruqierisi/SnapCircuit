/// How much steady decoration the device can afford (Phase 18F, brief
/// §19, PERF-004).
enum VisualQuality {
  /// Everything, including ambient pulses, crackles, device idle loops
  /// and the animated Home island.
  full,

  /// Ambient decoration off. Essential feedback (rotation, the travelling
  /// connection front, device power-up and shutdown, victories) stays.
  reduced,
}

/// Watches frame times and decides the [VisualQuality], with hysteresis
/// so it never flickers between modes. Pure: frames are fed in.
final class QualityGovernor {
  QualityGovernor({
    this.window = 90,
    this.budgetMicros = 25000,
    this.slowShare = 0.5,
    this.slowWindows = 2,
    this.recoverShare = 0.1,
    this.recoverWindows = 4,
  });

  /// Frames per judgement.
  final int window;

  /// A frame longer than this missed the budget (25 ms ≈ 40 fps).
  final int budgetMicros;

  /// Share of slow frames that makes a window slow…
  final double slowShare;

  /// …and consecutive slow windows that reduce quality.
  final int slowWindows;

  /// Share of slow frames at most that makes a window healthy…
  final double recoverShare;

  /// …and consecutive healthy windows that restore full quality.
  final int recoverWindows;

  VisualQuality _quality = VisualQuality.full;
  int _frames = 0;
  int _slow = 0;
  int _streak = 0;

  VisualQuality get quality => _quality;

  /// Records one frame's total time and returns the quality after it.
  VisualQuality record(int totalMicros) {
    _frames++;
    if (totalMicros > budgetMicros) _slow++;
    if (_frames < window) return _quality;
    final share = _slow / _frames;
    _frames = 0;
    _slow = 0;
    switch (_quality) {
      case VisualQuality.full:
        _streak = share >= slowShare ? _streak + 1 : 0;
        if (_streak >= slowWindows) {
          _quality = VisualQuality.reduced;
          _streak = 0;
        }
      case VisualQuality.reduced:
        _streak = share <= recoverShare ? _streak + 1 : 0;
        if (_streak >= recoverWindows) {
          _quality = VisualQuality.full;
          _streak = 0;
        }
    }
    return _quality;
  }
}
