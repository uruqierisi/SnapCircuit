/// Lives with offline regeneration from persisted timestamps (GDD §8,
/// TDD §6). Immutable; time is always passed in, never read here.
final class LivesState {
  const LivesState({required this.count, this.regenAnchorMs});

  /// Full lives for a new player.
  const LivesState.full(int max) : this(count: max);

  /// Lives available now (0…max).
  final int count;

  /// UTC epoch milliseconds from which the next life regenerates, or null
  /// when lives are full.
  final int? regenAnchorMs;

  /// Lives credited up to [nowMs].
  ///
  /// Adds one life per whole [regen] interval since the anchor, capped at
  /// [max]. A clock that moved backwards re-anchors to now and never grants
  /// lives; a missing or absurd anchor while not full restarts the timer.
  LivesState refresh({
    required int nowMs,
    required int max,
    required Duration regen,
  }) {
    if (count >= max) return LivesState(count: max);
    final anchor = regenAnchorMs;
    if (anchor == null || anchor > nowMs) {
      return LivesState(count: count, regenAnchorMs: nowMs);
    }
    final step = regen.inMilliseconds;
    final earned = (nowMs - anchor) ~/ step;
    final total = count + earned;
    if (total >= max) return LivesState(count: max);
    return LivesState(count: total, regenAnchorMs: anchor + earned * step);
  }

  /// Milliseconds until the next life at [nowMs], or null when full.
  /// Call on a refreshed state.
  int? millisUntilNext({
    required int nowMs,
    required int max,
    required Duration regen,
  }) {
    final anchor = regenAnchorMs;
    if (count >= max || anchor == null) return null;
    final remaining = anchor + regen.inMilliseconds - nowMs;
    return remaining < 0 ? 0 : remaining;
  }

  /// One life spent at [nowMs]. Returns null when no life is available.
  /// The regeneration timer starts when lives drop below full.
  LivesState? spend({required int nowMs, required int max}) {
    if (count <= 0) return null;
    return LivesState(
      count: count - 1,
      regenAnchorMs: count >= max ? nowMs : regenAnchorMs ?? nowMs,
    );
  }

  /// Lives refilled to [max] (coin refill or reward).
  LivesState refill(int max) => LivesState(count: max);

  /// One extra life (rewarded ad); full lives stop the timer.
  LivesState gainOne({required int max}) {
    final next = count + 1;
    return next >= max
        ? LivesState(count: max)
        : LivesState(count: next, regenAnchorMs: regenAnchorMs);
  }

  Map<String, Object?> toJson() => {
    'count': count,
    'regenAnchorMs': regenAnchorMs,
  };

  @override
  bool operator ==(Object other) =>
      other is LivesState &&
      other.count == count &&
      other.regenAnchorMs == regenAnchorMs;

  @override
  int get hashCode => Object.hash(count, regenAnchorMs);

  @override
  String toString() => 'LivesState($count, anchor: $regenAnchorMs)';
}
