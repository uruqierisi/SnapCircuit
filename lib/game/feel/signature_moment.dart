/// The achievements a win can earn (Phase 18F, brief §9), in priority
/// order: the first earned one is shown as the primary moment. Phase
/// 18F.1 §9.1 order: OVERCHARGE, CLUTCH, PERFECT, POWER SURGE, then the
/// rest (a world milestone outranks all of them in the presentation).
enum SignatureMoment {
  /// The fifth consecutive qualifying win of an OVERCHARGE cycle.
  overcharged,

  /// Won with the final available move.
  clutch,

  /// Solved in the level's verified minimum number of moves, with no
  /// booster (a booster could turn tiles without spending moves).
  perfect,

  /// One move switched on at least three unpowered devices.
  powerSurge,

  /// A Hard or Super Hard level with three stars (an efficiency
  /// achievement; never a claim of optimality).
  brilliant,

  /// The third consecutive qualifying win of an OVERCHARGE cycle.
  onFire,

  /// Completed without boosters, undo or shuffle. Too common to be a
  /// primary moment; only ever a supporting detail.
  cleanCircuit,
}

/// What the player did in a won attempt, as far as moments care.
final class WinFacts {
  const WinFacts({
    required this.stars,
    required this.movesUsed,
    required this.movesLeft,
    required this.boostersUsed,
    required this.undosUsed,
    required this.shufflesUsed,
    required this.minimumMoves,
    required this.difficult,
    required this.surge,
    required this.streakStage,
    required this.streakAdvanced,
  });

  final int stars;
  final int movesUsed;
  final int movesLeft;
  final int boostersUsed;
  final int undosUsed;
  final int shufflesUsed;

  /// The verified minimum number of moves, or null when the level's
  /// minimum is not proven (then PERFECT is never claimed).
  final int? minimumMoves;

  /// A Hard or Super Hard level.
  final bool difficult;

  /// A move of this attempt switched on three or more devices.
  final bool surge;

  /// OVERCHARGE stage after this win (0 = no qualifying streak, 1…5).
  final int streakStage;

  /// Whether this win moved the streak (a qualifying win).
  final bool streakAdvanced;

  bool get helped => boostersUsed > 0 || undosUsed > 0 || shufflesUsed > 0;
}

/// The moments chosen for one victory: one primary (or none) and at most
/// [maxSecondary] supporting details, never everything at once.
final class MomentPick {
  const MomentPick(this.primary, this.secondary);

  static const MomentPick none = MomentPick(null, []);
  static const int maxSecondary = 2;

  final SignatureMoment? primary;
  final List<SignatureMoment> secondary;

  /// Every moment earned (primary first).
  List<SignatureMoment> get all => [?primary, ...secondary];
}

abstract final class SignatureMoments {
  /// The shortest verified minimum that earns PERFECT CIRCUIT: a one- to
  /// three-move tutorial board is no feat (brief §9, no praise for
  /// trivial actions).
  static const int perfectFloor = 4;

  /// Every moment [facts] earns, in priority order.
  static List<SignatureMoment> earned(WinFacts f) => [
    if (f.streakAdvanced && f.streakStage == 5) SignatureMoment.overcharged,
    if (f.movesLeft == 0) SignatureMoment.clutch,
    if (f.minimumMoves case final min?
        when !f.helped && f.movesUsed == min && min >= perfectFloor)
      SignatureMoment.perfect,
    if (f.surge) SignatureMoment.powerSurge,
    if (f.difficult && f.stars == 3) SignatureMoment.brilliant,
    if (f.streakAdvanced && f.streakStage == 3) SignatureMoment.onFire,
    if (!f.helped) SignatureMoment.cleanCircuit,
  ];

  /// The primary moment and its supporting details for [facts].
  static MomentPick pick(WinFacts facts) {
    final all = earned(facts);
    if (all.isEmpty) return MomentPick.none;
    final first = all.first;
    if (first == SignatureMoment.cleanCircuit) {
      // Never praise the ordinary win: CLEAN CIRCUIT alone is a detail.
      return const MomentPick(null, [SignatureMoment.cleanCircuit]);
    }
    return MomentPick(
      first,
      all.skip(1).take(MomentPick.maxSecondary).toList(growable: false),
    );
  }
}
