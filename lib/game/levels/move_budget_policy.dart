import 'package:snap_circuit/game/levels/difficulty.dart';
import 'package:snap_circuit/game/levels/star_thresholds.dart';

/// Move budget and star thresholds derived from a verified solution cost
/// (GDD §10). Provisional tuning defaults, versioned with the campaign.
///
/// | Difficulty | Slack | 3★ | 2★ |
/// |---|---|---|---|
/// | tutorial | +6 | +2 | +4 |
/// | easy | +5 | +1 | +3 |
/// | medium | +4 | +1 | +2 |
/// | hard, advanced | +3 | +0 | +2 |
/// | expert | +2 (+3 if the cost is only an upper bound) | +0 | +1 (+2) |
///
/// Every budget and threshold is at least the verified cost, so three stars
/// are always achievable (never below a verified solution).
abstract final class MoveBudgetPolicy {
  static const int version = 1;

  static int budgetFor(
    int cost,
    Difficulty difficulty, {
    required bool costIsProvenMinimum,
  }) => cost + _slack(difficulty, costIsProvenMinimum);

  static StarThresholds starsFor(
    int cost,
    Difficulty difficulty, {
    required bool costIsProvenMinimum,
  }) {
    final (three, two) = switch (difficulty) {
      Difficulty.tutorial => (2, 4),
      Difficulty.easy => (1, 3),
      Difficulty.medium => (1, 2),
      Difficulty.hard || Difficulty.advanced => (0, 2),
      Difficulty.expert => (0, costIsProvenMinimum ? 1 : 2),
    };
    return StarThresholds(three: cost + three, two: cost + two);
  }

  static int _slack(Difficulty difficulty, bool proven) => switch (difficulty) {
    Difficulty.tutorial => 6,
    Difficulty.easy => 5,
    Difficulty.medium => 4,
    Difficulty.hard || Difficulty.advanced => 3,
    Difficulty.expert => proven ? 2 : 3,
  };
}
