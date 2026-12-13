import 'dart:math' as math;

/// What the game believes about internet access (D-067).
enum ConnectionStatus {
  /// Not checked yet this session.
  unknown,
  online,

  /// A check failed recently; still inside the grace period.
  unstable,

  /// Checks have failed for longer than the grace period.
  offline,
}

/// Connectivity timing, kept in config so it can be tuned (D-067).
final class ConnectivityConfig {
  const ConnectivityConfig({
    this.graceMs = 5000,
    this.playCheckMs = 15000,
    this.unstableCheckMs = 1500,
    this.offlineRetryMs = 3000,
    this.offlineRetryMaxMs = 15000,
    this.freshMs = 10000,
    this.probeTimeoutMs = 3000,
  });

  static const ConnectivityConfig standard = ConnectivityConfig();

  /// Failures shorter than this are treated as temporary interruptions.
  final int graceMs;

  /// Interval between checks while a level is being played.
  final int playCheckMs;

  /// Interval between checks during the grace period.
  final int unstableCheckMs;

  /// First automatic retry while offline; doubles up to [offlineRetryMaxMs].
  final int offlineRetryMs;
  final int offlineRetryMaxMs;

  /// A success newer than this lets a gate skip a fresh check.
  final int freshMs;

  /// Time allowed for one reachability probe.
  final int probeTimeoutMs;
}

/// The connectivity state machine (D-067). Pure: it only folds probe
/// results and timestamps, so timing is deterministic in tests.
final class ConnectionMonitor {
  const ConnectionMonitor({
    this.status = ConnectionStatus.unknown,
    this.lastOnlineMs,
    this.failingSinceMs,
    this.failures = 0,
  });

  final ConnectionStatus status;
  final int? lastOnlineMs;

  /// When the current run of failed checks began.
  final int? failingSinceMs;

  /// Failed checks in the current run.
  final int failures;

  bool get isOffline => status == ConnectionStatus.offline;

  /// Folds one probe result in. A failure right after a success starts
  /// the grace period; with no recent success (startup, already offline)
  /// it is offline at once. A clock that moved back restarts the run.
  ConnectionMonitor probed({
    required bool reachable,
    required int nowMs,
    required ConnectivityConfig config,
  }) {
    if (reachable) {
      return ConnectionMonitor(
        status: ConnectionStatus.online,
        lastOnlineMs: nowMs,
      );
    }
    final since = switch (failingSinceMs) {
      final s? when s <= nowMs => s,
      _ => nowMs,
    };
    final graceful =
        status == ConnectionStatus.online ||
        status == ConnectionStatus.unstable;
    return ConnectionMonitor(
      status: graceful && nowMs - since < config.graceMs
          ? ConnectionStatus.unstable
          : ConnectionStatus.offline,
      lastOnlineMs: lastOnlineMs,
      failingSinceMs: since,
      failures: failures + 1,
    );
  }

  /// Whether a gate may trust the last check without probing again.
  bool isFresh(int nowMs, ConnectivityConfig config) {
    final last = lastOnlineMs;
    return status == ConnectionStatus.online &&
        last != null &&
        nowMs >= last &&
        nowMs - last < config.freshMs;
  }

  /// Delay before the next automatic check while being watched.
  int nextCheckMs(ConnectivityConfig config) => switch (status) {
    ConnectionStatus.unknown || ConnectionStatus.online => config.playCheckMs,
    ConnectionStatus.unstable => config.unstableCheckMs,
    ConnectionStatus.offline => math.min(
      config.offlineRetryMs * (1 << math.min(math.max(failures - 1, 0), 4)),
      config.offlineRetryMaxMs,
    ),
  };
}
