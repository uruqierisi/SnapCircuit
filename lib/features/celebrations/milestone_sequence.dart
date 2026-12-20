import 'dart:math' as math;

import 'package:snap_circuit/features/celebrations/celebration_timeline.dart';

/// Beats of the full-screen Sector Complete and World Complete sequences
/// (Phase 18D), over the same reveal t = 0…1 as [CelebrationTimeline], so
/// a tap still skips to the end and reduced motion shows the final frame.
/// Pure functions: the painters, the widgets and the tests agree.
abstract final class MilestoneSequence {
  static double _seg(double t, double a, double b) =>
      ((t - a) / (b - a)).clamp(0.0, 1.0);

  static double _ease(double k) => 1 - math.pow(1 - k, 3).toDouble();

  // ---- Sector Complete -------------------------------------------------

  /// Where the energy front is on the sector chain, in node units: it
  /// enters from the left (−[entry]) during the charge and reaches the
  /// last completed node (`done - 1`) at ignition, then runs on to the
  /// newly opened node (`done`) during [reveal].
  static const double entry = 0.6;

  static double front(double t, int done) {
    final last = math.max(0, done - 1).toDouble();
    final charge = CelebrationTimeline.charge(t);
    final run = -entry + charge * (last + entry);
    return t < CelebrationTimeline.ignite ? run : last + reveal(t);
  }

  /// The reveal time at which the front reaches completed node [i] (for
  /// its click), or null for nodes it reaches at ignition or later.
  static double? nodeTime(int i, int done) {
    final last = math.max(0, done - 1);
    if (i >= last) return null;
    final charge = (i + entry) / (last + entry);
    return CelebrationTimeline.chargeStart +
        charge * (CelebrationTimeline.ignite - CelebrationTimeline.chargeStart);
  }

  /// 0…1 while energy crosses from the last completed node to the new one.
  static double reveal(double t) =>
      _ease(_seg(t, CelebrationTimeline.ignite + 0.02, 0.66));

  /// How lit node [i] is (0…1): completed nodes light as the front passes
  /// them, the new node lights once the front arrives, later nodes stay
  /// dark.
  static double nodeLit(double t, int i, int done) {
    if (i > done) return 0;
    final f = front(t, done);
    return _ease(((f - i) / 0.35 + 1).clamp(0.0, 1.0));
  }

  /// The lock of the last completed node: a ring that snaps from wide to
  /// tight right at ignition (0 before, 1 settled).
  static double lock(double t) =>
      _ease(_seg(t, CelebrationTimeline.ignite - 0.04, 0.6));

  // ---- World Complete --------------------------------------------------

  /// The island rises into place.
  static double islandIn(double t) => _ease(_seg(t, 0, 0.16));

  /// Light spreading over the island from its reactor, 0…1.
  static double spread(double t) => _seg(t, 0.14, CelebrationTimeline.ignite);

  /// The crest (trophy) pops in after the reactor burst.
  static double crest(double t) => _seg(t, 0.52, 0.68);

  /// The next world's island glides in.
  static double next(double t) => _ease(_seg(t, 0.7, 0.88));

  /// Camera: a slow push in while the world lights (1.06 → 1).
  static double zoom(double t) => 1.06 - 0.06 * _ease(_seg(t, 0, 0.55));
}
