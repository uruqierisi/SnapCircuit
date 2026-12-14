import 'package:snap_circuit/game/levels/difficulty.dart';

/// How a won level is presented (Phase 17, D-072), derived only from the
/// level's shipped difficulty class: no new rewards, no new rules.
enum LevelPrestige {
  /// Tutorial, easy, medium and hard classes.
  normal,

  /// The advanced class.
  hard,

  /// The expert class (expert-wave and milestone levels).
  superHard;

  static LevelPrestige of(Difficulty d) => switch (d) {
    Difficulty.tutorial ||
    Difficulty.easy ||
    Difficulty.medium ||
    Difficulty.hard => normal,
    Difficulty.advanced => hard,
    Difficulty.expert => superHard,
  };

  /// Ribbon text, or null for normal levels.
  String? get ribbon => switch (this) {
    normal => null,
    hard => 'HARD LEVEL',
    superHard => 'SUPER HARD LEVEL',
  };
}
