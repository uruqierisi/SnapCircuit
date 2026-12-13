import 'package:snap_circuit/services/ads/ad_service.dart';

/// A scripted live ad provider for widget tests: each show returns the
/// next queued result. Kinds in [ready] are loaded.
final class ScriptedAdService implements AdService {
  ScriptedAdService({Set<AdKind>? ready, List<AdResult>? results})
    : ready = ready ?? {AdKind.rewarded, AdKind.interstitial},
      results = results ?? [];

  final Set<AdKind> ready;
  final List<AdResult> results;
  final List<AdKind> shown = [];
  int loads = 0;

  @override
  bool get isLive => true;

  @override
  String get name => 'scripted';

  @override
  Future<void> initialize() async {}

  @override
  bool isReady(AdKind kind) => ready.contains(kind);

  @override
  Future<void> load(AdKind kind) async => loads++;

  @override
  Future<AdResult> show(AdKind kind) async {
    shown.add(kind);
    return results.isEmpty
        ? const AdFailed(AdFailure.noFill)
        : results.removeAt(0);
  }

  @override
  Future<void> dispose() async {}
}
