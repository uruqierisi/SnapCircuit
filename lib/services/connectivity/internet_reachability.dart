/// Verifies real internet access, not just an active network interface
/// (D-067). Implementations send no identifiers and read no content.
abstract interface class InternetReachability {
  /// Whether the internet answered within [timeout].
  Future<bool> isReachable(Duration timeout);
}

/// Always reachable: the default outside the app's composition root
/// (widget tests, tools), so nothing there touches the network.
final class AssumedReachable implements InternetReachability {
  const AssumedReachable();

  @override
  Future<bool> isReachable(Duration timeout) async => true;
}
