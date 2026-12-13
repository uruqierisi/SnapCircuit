import 'dart:collection';

import 'package:snap_circuit/game/analytics/analytics_event.dart';

/// Where measurements go (Phase 13, D-069). Features depend on this
/// interface only. No implementation sends anything off the device: an
/// external provider needs the owner's approval and the store privacy
/// disclosures first.
abstract interface class AnalyticsSink {
  void record(AnalyticsEvent event);
}

/// Discards everything: the release default.
final class NoAnalytics implements AnalyticsSink {
  const NoAnalytics();

  @override
  void record(AnalyticsEvent event) {}
}

/// Bounded, in-memory diagnostics for debug builds: the most recent
/// [capacity] events and a count per event name. Never persisted, never
/// sent; gone when the app closes.
final class LocalDiagnostics implements AnalyticsSink {
  LocalDiagnostics({required this.now, this.capacity = 200})
    : assert(capacity > 0, 'capacity must be positive');

  final int Function() now;
  final int capacity;
  final ListQueue<({int atMs, AnalyticsEvent event})> _recent = ListQueue();
  final Map<String, int> _counts = {};

  /// Oldest first.
  List<({int atMs, AnalyticsEvent event})> get recent =>
      List.unmodifiable(_recent);

  Map<String, int> get counts => Map.unmodifiable(_counts);

  @override
  void record(AnalyticsEvent event) {
    _recent.addLast((atMs: now(), event: event));
    while (_recent.length > capacity) {
      _recent.removeFirst();
    }
    _counts.update(event.name, (n) => n + 1, ifAbsent: () => 1);
  }
}
