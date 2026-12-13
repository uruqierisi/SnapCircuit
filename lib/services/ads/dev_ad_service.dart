import 'package:snap_circuit/services/ads/ad_service.dart';

/// How the development stand-in for an ad ended, as chosen by the tester.
enum DevAdOutcome { completed, cancelled, interrupted }

/// Shows the development stand-in (a clearly labelled sheet, never a real
/// advertisement) and reports how the tester closed it.
typedef DevAdPresenter = Future<DevAdOutcome> Function(AdKind kind);

/// A **development-only** fake provider (Phase 11, D-064). It shows no
/// real advertisement, contacts no network and earns nothing. The
/// composition root never builds it in a release build
/// (`adServiceFor`). It models loading, no fill, being offline,
/// cancellation and interruption, so every
/// path of the real flow can be tested without an ad account.
final class DevAdService implements AdService {
  DevAdService(
    this._present, {
    this.loadDelay = const Duration(milliseconds: 300),
  });

  final DevAdPresenter _present;
  final Duration loadDelay;

  /// Simulated connectivity and fill; tests flip these.
  bool offline = false;
  bool noFill = false;

  final Set<AdKind> _ready = {};
  int _views = 0;
  bool _disposed = false;

  @override
  bool get isLive => true;

  @override
  String get name => 'development fake';

  @override
  Future<void> initialize() async {
    for (final kind in AdKind.values) {
      await load(kind);
    }
  }

  @override
  bool isReady(AdKind kind) => !_disposed && _ready.contains(kind);

  @override
  Future<void> load(AdKind kind) async {
    if (_disposed) return;
    await Future<void>.delayed(loadDelay);
    if (offline || noFill || _disposed) {
      _ready.remove(kind);
      return;
    }
    _ready.add(kind);
  }

  @override
  Future<AdResult> show(AdKind kind) async {
    if (_disposed) return const AdFailed(AdFailure.disabled);
    if (!_ready.remove(kind)) {
      return AdFailed(offline ? AdFailure.offline : AdFailure.noFill);
    }
    return switch (await _present(kind)) {
      DevAdOutcome.completed => AdCompleted(
        'dev-${kind.name}-${DateTime.now().microsecondsSinceEpoch}-${++_views}',
      ),
      DevAdOutcome.cancelled => const AdCancelled(),
      DevAdOutcome.interrupted => const AdInterrupted(),
    };
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _ready.clear();
  }
}
