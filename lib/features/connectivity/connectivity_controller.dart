import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/features/analytics/analytics_providers.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/game/analytics/analytics_event.dart';
import 'package:snap_circuit/game/connectivity/connection_monitor.dart';
import 'package:snap_circuit/services/connectivity/internet_reachability.dart';

/// The reachability check; [AssumedReachable] unless the composition
/// root installs the real one.
final reachabilityProvider = Provider<InternetReachability>(
  (_) => const AssumedReachable(),
);

final connectivityConfigProvider = Provider<ConnectivityConfig>(
  (_) => ConnectivityConfig.standard,
);

/// Internet status for gameplay (D-067). Checks run only on demand
/// (gates) and, while something watches (a level on screen, the
/// connection overlay), on a timer and when the app returns to the
/// foreground. Concurrent checks share one probe.
final class ConnectivityController extends Notifier<ConnectionMonitor> {
  Future<bool>? _inFlight;
  Timer? _timer;
  AppLifecycleListener? _lifecycle;
  int _watchers = 0;

  @override
  ConnectionMonitor build() {
    ref.onDispose(_stop);
    return const ConnectionMonitor();
  }

  ConnectivityConfig get _config => ref.read(connectivityConfigProvider);

  /// Probes now (or joins the probe in flight); true when reachable.
  Future<bool> check() => _inFlight ??= _probe().whenComplete(() {
    _inFlight = null;
  });

  /// True when a recent check succeeded, without probing.
  bool get isFresh => state.isFresh(ref.read(clockProvider)(), _config);

  /// Starts automatic checks until a matching [unwatch].
  void watch() {
    _watchers++;
    if (_watchers > 1) return;
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(check()));
    unawaited(check());
  }

  void unwatch() {
    if (_watchers == 0) return;
    _watchers--;
    if (_watchers == 0) _stop();
  }

  Future<bool> _probe() async {
    final config = _config;
    final ok = await ref
        .read(reachabilityProvider)
        .isReachable(Duration(milliseconds: config.probeTimeoutMs));
    if (!ref.mounted) return ok;
    final before = state;
    final now = ref.read(clockProvider)();
    state = state.probed(reachable: ok, nowMs: now, config: config);
    _measure(before, state, now);
    _schedule();
    return ok;
  }

  /// Connectivity interruptions (Phase 13): when play-blocking loss
  /// starts, and how long it lasted once the connection is back.
  void _measure(ConnectionMonitor before, ConnectionMonitor after, int now) {
    final sink = ref.read(analyticsProvider);
    if (after.isOffline && !before.isOffline) {
      sink.record(AnalyticsEvent('connection_lost'));
    } else if (before.isOffline && after.status == ConnectionStatus.online) {
      final since = before.failingSinceMs ?? now;
      sink.record(
        AnalyticsEvent('connection_restored', {
          'offline_seconds': ((now - since) / 1000).round().clamp(0, 86400),
        }),
      );
    }
  }

  void _schedule() {
    _timer?.cancel();
    if (_watchers == 0) return;
    _timer = Timer(
      Duration(milliseconds: state.nextCheckMs(_config)),
      () => unawaited(check()),
    );
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    _lifecycle?.dispose();
    _lifecycle = null;
  }
}

final connectivityControllerProvider =
    NotifierProvider<ConnectivityController, ConnectionMonitor>(
      ConnectivityController.new,
    );
