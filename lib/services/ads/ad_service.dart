/// The kinds of advertisement the game can request (GDD §16).
enum AdKind { rewarded, interstitial }

/// Why an advertisement could not be shown.
enum AdFailure {
  /// No network, so nothing could load.
  offline,

  /// The provider had nothing to show (no fill, error, timeout).
  noFill,

  /// Ads are switched off, or no provider is configured.
  disabled,
}

/// How one display ended. Only [AdCompleted] may lead to a reward.
sealed class AdResult {
  const AdResult();
}

/// The player watched to the end. [token] is unique per completed view;
/// the game pays each token once, so a duplicated callback is harmless.
final class AdCompleted extends AdResult {
  const AdCompleted(this.token);
  final String token;
}

/// The player closed the ad before it finished.
final class AdCancelled extends AdResult {
  const AdCancelled();
}

/// The app went to the background (or was interrupted) while showing.
final class AdInterrupted extends AdResult {
  const AdInterrupted();
}

/// Nothing was shown.
final class AdFailed extends AdResult {
  const AdFailed(this.failure);
  final AdFailure failure;
}

/// Advertising provider (Phase 11, D-064). Features depend on this
/// interface only; the composition root picks the implementation.
/// Gameplay never waits on it: every call may fail, and the game stays
/// fully playable offline and with [NoAdService].
abstract interface class AdService {
  /// True only for a provider that can really show ads.
  bool get isLive;

  /// A short label for diagnostics and the dev settings line.
  String get name;

  Future<void> initialize();

  /// Whether an ad of [kind] is loaded and can show now.
  bool isReady(AdKind kind);

  /// Starts loading an ad of [kind]; failures leave [isReady] false.
  Future<void> load(AdKind kind);

  /// Shows an ad of [kind] and reports how it ended.
  Future<AdResult> show(AdKind kind);

  Future<void> dispose();
}

/// No advertising at all: the default, and the only provider a release
/// build uses until the owner configures a real one.
final class NoAdService implements AdService {
  const NoAdService();

  @override
  bool get isLive => false;

  @override
  String get name => 'none';

  @override
  Future<void> initialize() async {}

  @override
  bool isReady(AdKind kind) => false;

  @override
  Future<void> load(AdKind kind) async {}

  @override
  Future<AdResult> show(AdKind kind) async =>
      const AdFailed(AdFailure.disabled);

  @override
  Future<void> dispose() async {}
}
