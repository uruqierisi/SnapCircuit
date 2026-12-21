import 'dart:math' as math;

/// The coin counter while a reward is presented (Phase 18F, P0).
///
/// A reward is saved the moment it is earned (exactly once, independent
/// of any animation). The counter, though, keeps the balance the player
/// saw before the reward until the presentation starts, then rises to
/// the saved balance as the reward lands, and never falls back on the
/// way. Economic correctness never depends on this class: it only
/// decides which number is drawn.
final class BalanceHold {
  int? _before;
  int? _after;
  int _peak = 0;

  /// Whether a reward is being held back for presentation.
  bool get holding => _before != null;

  /// Starts holding at [shown], the number on screen right now, before
  /// the reward is saved.
  void hold(int shown) {
    _before = shown;
    _after = null;
    _peak = shown;
  }

  /// The reward was saved: the balance is now [after].
  void settled(int after) {
    if (_before != null) _after = after;
  }

  /// Ends the presentation (a new attempt, a failed save, disposal): the
  /// counter shows the real balance again.
  void release() {
    _before = null;
    _after = null;
  }

  /// The number to draw when the saved balance is [wallet] and [landed]
  /// (0…1) of the reward presentation has arrived.
  int shown(int wallet, double landed) {
    final before = _before;
    if (before == null) return wallet;
    final after = _after;
    // Still saving: keep what the player saw (never more than they have).
    if (after == null) return math.min(before, wallet);
    // The balance changed for another reason since: show the truth.
    if (after != wallet) return wallet;
    final value = shownDuring(before: before, after: after, landed: landed);
    _peak = math.max(_peak, value);
    return math.min(_peak, after);
  }

  /// The counter between [before] and [after] once [landed] (0…1) of
  /// the reward has arrived. A balance that did not grow is shown as is.
  static int shownDuring({
    required int before,
    required int after,
    required double landed,
  }) {
    if (after <= before) return after;
    final k = landed.isNaN ? 0.0 : landed.clamp(0.0, 1.0);
    return before + ((after - before) * k).floor();
  }
}
