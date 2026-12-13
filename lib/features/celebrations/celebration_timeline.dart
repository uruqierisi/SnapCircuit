import 'dart:math' as math;

/// The beats of a celebration reveal, over t = 0…1 (Phase 11.5, D-065).
/// Pure functions, so the painter, the widget and the tests agree.
///
/// 0.00–0.18  the card rises; the device or sector stands dark
/// 0.14–0.50  energy arcs run in from the ring (the charge)
/// 0.50       ignition: a flash, sparks, the art switches on
/// 0.55–0.85  the name, progress and bar settle; the bar fills
/// 0.80–0.95  the actions appear and become usable
abstract final class CelebrationTimeline {
  static const double chargeStart = 0.14;
  static const double ignite = 0.5;
  static const double barStart = 0.62;
  static const double barEnd = 0.84;
  static const double actions = 0.8;

  static double _seg(double t, double a, double b) =>
      ((t - a) / (b - a)).clamp(0.0, 1.0);

  static double _ease(double k) => 1 - math.pow(1 - k, 3).toDouble();

  /// Card entrance (scale and fade), 0…1.
  static double enter(double t) => _ease(_seg(t, 0, 0.18));

  /// How far the charge arcs have travelled, 0…1.
  static double charge(double t) => _seg(t, chargeStart, ignite);

  /// How lit the art is: dark until ignition, then on.
  static double lit(double t) => _ease(_seg(t, ignite, ignite + 0.1));

  /// The ignition flash, peaking just after [ignite].
  static double flash(double t) {
    final k = _seg(t, ignite, ignite + 0.16);
    return k <= 0 || k >= 1 ? 0 : math.sin(k * math.pi) * (1 - k * 0.4);
  }

  /// Spark burst radius after ignition, 0…1 (0 before).
  static double burst(double t) => _ease(_seg(t, ignite, ignite + 0.3));

  /// Text below the art.
  static double details(double t) => _ease(_seg(t, 0.56, 0.74));

  /// Progress bar fill between the old and new values, 0…1.
  static double bar(double t) => _ease(_seg(t, barStart, barEnd));

  /// The actions fade in; usable once fully shown or skipped.
  static double buttons(double t) => _ease(_seg(t, actions, 0.95));
}
