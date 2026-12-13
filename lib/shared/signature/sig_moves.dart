import 'dart:math' as math;

/// Warning level of the moves counter. Each level has its own label and
/// glyph, so it reads without colour (WCAG 1.4.1).
enum SigMovesLevel {
  normal('MOVES'),
  low('LOW'),
  critical('LAST MOVE'),
  zero('NO MOVES');

  const SigMovesLevel(this.label);

  final String label;

  /// Low and critical counters show a warning glyph; zero a crossed one.
  bool get warns => this != normal;

  /// The level for [left] of [budget] moves: low from the last quarter
  /// (at least two moves), critical on the very last move. A fresh board
  /// is never "low", however small its budget.
  static SigMovesLevel of(int left, int budget) {
    if (left <= 0) return zero;
    if (left >= budget) return normal;
    if (left == 1) return critical;
    final threshold = math.max(2, (budget * 0.25).ceil());
    return left <= threshold ? low : normal;
  }
}
