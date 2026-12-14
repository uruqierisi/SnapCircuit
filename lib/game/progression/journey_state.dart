/// Journey Rewards claims (Phase 17, D-072). Nodes up to [through] are
/// settled (claimed, or reached before Journey Rewards existed); [claimed]
/// holds the claimed nodes after it. Claims usually happen in order, so
/// [compact] keeps [claimed] small even after thousands of nodes.
final class JourneyState {
  JourneyState({
    this.baseline = 0,
    this.through = 0,
    Set<int> claimed = const {},
  }) : claimed = Set.unmodifiable(claimed) {
    if (baseline < 0 || through < baseline) {
      throw ArgumentError('journey through $through < baseline $baseline');
    }
    if (claimed.any((l) => l <= through)) {
      throw ArgumentError.value(claimed, 'claimed', 'must be after $through');
    }
  }

  static final JourneyState empty = JourneyState();

  /// Levels completed when the save upgraded to Journey Rewards: their
  /// nodes are shown as reached but pay nothing (no retroactive lump).
  final int baseline;

  /// Every node up to this level is settled.
  final int through;

  /// Claimed nodes after [through].
  final Set<int> claimed;

  bool isSettled(int level) => level <= through || claimed.contains(level);

  /// Whether [level]'s node was reached before Journey Rewards existed.
  bool isLegacy(int level) => level <= baseline;

  /// Records the claim of node [level] and folds the contiguous run of
  /// claims into [through]; nodes are [interval] levels apart.
  JourneyState claim(int level, {required int interval}) => JourneyState(
    baseline: baseline,
    through: through,
    claimed: {...claimed, level},
  ).compact(interval);

  JourneyState compact(int interval) {
    var next = through;
    final rest = {...claimed};
    while (rest.remove(next + interval)) {
      next += interval;
    }
    if (next == through) return this;
    return JourneyState(baseline: baseline, through: next, claimed: rest);
  }

  static const Set<String> keys = {'baseline', 'through', 'claimed'};

  Map<String, Object?> toJson() => {
    'baseline': baseline,
    'through': through,
    'claimed': claimed.toList()..sort(),
  };

  static JourneyState fromJson(Map<String, Object?> json) {
    if (json.keys.toSet().difference(keys).isNotEmpty ||
        !keys.every(json.containsKey)) {
      throw FormatException('journey keys must be $keys', json.keys.toString());
    }
    int count(String key) {
      final v = json[key];
      if (v is int && v >= 0) return v;
      throw FormatException('journey.$key must be a non-negative integer', v);
    }

    final raw = json['claimed'];
    if (raw is! List<Object?> || raw.any((v) => v is! int)) {
      throw FormatException('journey.claimed must be integers', raw);
    }
    try {
      return JourneyState(
        baseline: count('baseline'),
        through: count('through'),
        claimed: raw.cast<int>().toSet(),
      );
    } on ArgumentError catch (e) {
      throw FormatException('journey is inconsistent: ${e.message}');
    }
  }

  @override
  bool operator ==(Object other) =>
      other is JourneyState &&
      other.baseline == baseline &&
      other.through == through &&
      other.claimed.length == claimed.length &&
      other.claimed.containsAll(claimed);

  @override
  int get hashCode =>
      Object.hash(baseline, through, Object.hashAllUnordered(claimed));
}
