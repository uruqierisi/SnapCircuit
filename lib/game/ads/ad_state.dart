/// Saved advertising progress (Phase 11, D-064): today's Watch & Earn
/// count, recently used reward tokens (so a duplicated reward callback
/// pays once) and the interstitial pacing.
final class AdState {
  const AdState({
    this.day,
    this.watched = 0,
    this.tokens = const {},
    this.lastRewardedMs,
    this.lastInterstitialMs,
    this.completions = 0,
    this.presentedDay,
  });

  static const AdState empty = AdState();

  /// The local day [watched] counts.
  final int? day;

  /// Watch & Earn rewards collected on [day].
  final int watched;

  /// Reward token → local day it was used. Kept for two days.
  final Map<String, int> tokens;

  final int? lastRewardedMs;
  final int? lastInterstitialMs;

  /// Levels completed since the last interstitial.
  final int completions;

  /// The local day Power Charge last opened by itself (Phase 18E): at
  /// most once a day. Null in saves from before Phase 18E.
  final int? presentedDay;

  int watchedOn(int today) => day == today ? watched : 0;

  bool used(String token) => tokens.containsKey(token);

  /// Records reward [token] on [today], dropping tokens older than a day.
  Map<String, int> tokensWith(String token, int today) => Map.unmodifiable({
    for (final e in tokens.entries)
      if (e.value >= today - 1) e.key: e.value,
    token: today,
  });

  AdState copyWith({
    int? day,
    int? watched,
    Map<String, int>? tokens,
    int? lastRewardedMs,
    int? lastInterstitialMs,
    int? completions,
    int? presentedDay,
  }) => AdState(
    day: day ?? this.day,
    watched: watched ?? this.watched,
    tokens: tokens ?? this.tokens,
    lastRewardedMs: lastRewardedMs ?? this.lastRewardedMs,
    lastInterstitialMs: lastInterstitialMs ?? this.lastInterstitialMs,
    completions: completions ?? this.completions,
    presentedDay: presentedDay ?? this.presentedDay,
  );

  Map<String, Object?> toJson() => {
    'day': day,
    'watched': watched,
    'tokens': tokens,
    'lastRewardedMs': lastRewardedMs,
    'lastInterstitialMs': lastInterstitialMs,
    'completions': completions,
    // Only once set, so saves written without Power Charge are unchanged.
    'presentedDay': ?presentedDay,
  };

  static AdState fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('ads must be an object');
    }
    int? optional(String key) => switch (json[key]) {
      null => null,
      final int v when v >= 0 => v,
      _ => throw FormatException('ads.$key must be a natural number'),
    };
    int natural(String key) => switch (json[key]) {
      final int v when v >= 0 => v,
      _ => throw FormatException('ads.$key must be a natural number'),
    };
    final tokens = json['tokens'];
    if (tokens is! Map<String, Object?> ||
        tokens.values.any((d) => d is! int)) {
      throw const FormatException('ads.tokens must map tokens to days');
    }
    return AdState(
      day: optional('day'),
      watched: natural('watched'),
      tokens: Map.unmodifiable(tokens.cast<String, int>()),
      lastRewardedMs: optional('lastRewardedMs'),
      lastInterstitialMs: optional('lastInterstitialMs'),
      completions: natural('completions'),
      presentedDay: optional('presentedDay'),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AdState &&
      other.day == day &&
      other.watched == watched &&
      other.lastRewardedMs == lastRewardedMs &&
      other.lastInterstitialMs == lastInterstitialMs &&
      other.completions == completions &&
      other.presentedDay == presentedDay &&
      other.tokens.length == tokens.length &&
      tokens.entries.every((e) => other.tokens[e.key] == e.value);

  @override
  int get hashCode => Object.hash(
    day,
    watched,
    lastRewardedMs,
    lastInterstitialMs,
    completions,
    presentedDay,
    Object.hashAllUnordered(
      tokens.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );
}
