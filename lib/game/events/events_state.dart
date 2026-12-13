/// Progress in one event occurrence.
final class EventProgress {
  const EventProgress({this.value = 0, this.claimed = const {}});

  static const EventProgress empty = EventProgress();

  /// The metric so far (capped at the final milestone).
  final int value;

  /// Indexes of milestones whose crate was opened.
  final Set<int> claimed;

  EventProgress copyWith({int? value, Set<int>? claimed}) => EventProgress(
    value: value ?? this.value,
    claimed: claimed ?? this.claimed,
  );

  Map<String, Object?> toJson() => {
    'value': value,
    'claimed': (claimed.toList()..sort()),
  };

  static EventProgress fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('event progress must be an object');
    }
    final value = json['value'];
    final claimed = json['claimed'];
    if (value is! int || value < 0) {
      throw const FormatException('event value must be a natural number');
    }
    if (claimed is! List<Object?> || claimed.any((i) => i is! int || i < 0)) {
      throw const FormatException('event claims must be natural numbers');
    }
    final set = claimed.cast<int>().toSet();
    if (set.length != claimed.length) {
      throw const FormatException('event claims must be unique');
    }
    return EventProgress(value: value, claimed: Set.unmodifiable(set));
  }

  @override
  bool operator ==(Object other) =>
      other is EventProgress &&
      other.value == value &&
      other.claimed.length == claimed.length &&
      other.claimed.containsAll(claimed);

  @override
  int get hashCode => Object.hash(value, Object.hashAllUnordered(claimed));
}

/// Saved event progress (Phase 10, D-063), keyed by occurrence id
/// (`reactor-20444`). Only current and recently ended events are kept.
final class EventsState {
  const EventsState([this.progress = const {}]);

  static const EventsState empty = EventsState();

  final Map<String, EventProgress> progress;

  EventProgress of(String id) => progress[id] ?? EventProgress.empty;

  EventsState put(String id, EventProgress p) =>
      EventsState(Map.unmodifiable({...progress, id: p}));

  EventsState without(Iterable<String> ids) {
    final drop = ids.toSet();
    return EventsState(
      Map.unmodifiable({
        for (final e in progress.entries)
          if (!drop.contains(e.key)) e.key: e.value,
      }),
    );
  }

  Map<String, Object?> toJson() => {
    for (final e in progress.entries) e.key: e.value.toJson(),
  };

  static EventsState fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('events must be an object');
    }
    return EventsState(
      Map.unmodifiable({
        for (final e in json.entries) e.key: EventProgress.fromJson(e.value),
      }),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is EventsState &&
      other.progress.length == progress.length &&
      progress.entries.every((e) => other.progress[e.key] == e.value);

  @override
  int get hashCode => Object.hashAllUnordered(
    progress.entries.map((e) => Object.hash(e.key, e.value)),
  );
}
