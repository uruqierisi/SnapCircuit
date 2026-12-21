/// Campaign progress: best stars per level and how far the player may go
/// (GDD §9–10). Immutable.
final class ProgressState {
  ProgressState({
    required this.unlockedLevel,
    Map<String, int> bestStars = const {},
    this.attemptCounter = 0,
    Map<String, int> rewardedStars = const {},
  }) : bestStars = Map.unmodifiable(bestStars),
       rewardedStars = Map.unmodifiable(rewardedStars) {
    if (unlockedLevel < 1) throw ArgumentError.value(unlockedLevel);
    if (attemptCounter < 0) throw ArgumentError.value(attemptCounter);
    for (final stars in [...bestStars.values, ...rewardedStars.values]) {
      if (stars < 1 || stars > 3) throw ArgumentError.value(stars, 'stars');
    }
  }

  /// A new player: level 1 unlocked, nothing completed.
  factory ProgressState.initial() => ProgressState(unlockedLevel: 1);

  /// Highest campaign level number the player may start.
  final int unlockedLevel;

  /// Best stars (1–3) by level id; absent means never completed.
  final Map<String, int> bestStars;

  /// Attempts started so far; the source of unique attempt ids.
  final int attemptCounter;

  /// Best stars already paid for before a campaign reset (D-098), by level
  /// id. A replay after the reset never pays those stars again.
  final Map<String, int> rewardedStars;

  int starsFor(String levelId) => bestStars[levelId] ?? 0;

  /// The stars a win on [levelId] has already been paid for: the best of
  /// this campaign run and of any run before a reset.
  int rewardBaseline(String levelId) {
    final now = starsFor(levelId);
    final before = rewardedStars[levelId] ?? 0;
    return now > before ? now : before;
  }

  int get totalStars => bestStars.values.fold(0, (sum, s) => sum + s);

  bool isUnlocked(int levelNumber) => levelNumber <= unlockedLevel;

  /// Reserves the next attempt id.
  (ProgressState, String) nextAttempt() {
    final next = attemptCounter + 1;
    return (_copy(attemptCounter: next), 'a$next');
  }

  /// Records a win on level [levelNumber] ([levelId]) with [stars]. Best
  /// stars never go down, and the next level unlocks (up to [lastLevel]).
  ProgressState recordWin({
    required String levelId,
    required int levelNumber,
    required int stars,
    required int lastLevel,
  }) {
    RangeError.checkValueInInterval(stars, 1, 3, 'stars');
    final best = starsFor(levelId);
    final unlock = levelNumber + 1 > lastLevel ? lastLevel : levelNumber + 1;
    return _copy(
      bestStars: {...bestStars, levelId: stars > best ? stars : best},
      unlockedLevel: unlock > unlockedLevel ? unlock : unlockedLevel,
    );
  }

  ProgressState _copy({
    int? unlockedLevel,
    Map<String, int>? bestStars,
    int? attemptCounter,
  }) => ProgressState(
    unlockedLevel: unlockedLevel ?? this.unlockedLevel,
    bestStars: bestStars ?? this.bestStars,
    attemptCounter: attemptCounter ?? this.attemptCounter,
    rewardedStars: rewardedStars,
  );

  Map<String, Object?> toJson() => {
    'unlockedLevel': unlockedLevel,
    'bestStars': {
      for (final key in bestStars.keys.toList()..sort()) key: bestStars[key],
    },
    'attemptCounter': attemptCounter,
    'rewardedStars': {
      for (final key in rewardedStars.keys.toList()..sort())
        key: rewardedStars[key],
    },
  };

  @override
  bool operator ==(Object other) =>
      other is ProgressState &&
      other.unlockedLevel == unlockedLevel &&
      other.attemptCounter == attemptCounter &&
      other.bestStars.length == bestStars.length &&
      bestStars.entries.every((e) => other.bestStars[e.key] == e.value) &&
      other.rewardedStars.length == rewardedStars.length &&
      rewardedStars.entries.every((e) => other.rewardedStars[e.key] == e.value);

  @override
  int get hashCode => Object.hash(
    unlockedLevel,
    attemptCounter,
    Object.hashAllUnordered(
      bestStars.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    Object.hashAllUnordered(
      rewardedStars.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );
}
