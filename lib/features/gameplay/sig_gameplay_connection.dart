import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/features/connectivity/connectivity_controller.dart';
import 'package:snap_circuit/features/connectivity/require_online.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_flow.dart';
import 'package:snap_circuit/game/connectivity/connection_monitor.dart';

/// Mandatory internet during play (D-067). While a level is on screen
/// the connection is checked periodically and on return from the
/// background. After the grace period of failed checks, the attempt is
/// saved as it is and the connection overlay takes every touch until the
/// player continues online or goes HOME. Nothing about the attempt
/// changes: no life, move, coin or booster is lost, and HOME leaves the
/// saved attempt to resume later.
mixin SigGameplayConnection on SigGameplayFlow {
  late final ConnectivityController _connectivity;
  ProviderSubscription<ConnectionMonitor>? _connection;

  @override
  void initState() {
    super.initState();
    _connectivity = ref.read(connectivityControllerProvider.notifier)..watch();
    _connection = ref.listenManual(
      connectivityControllerProvider,
      (_, next) => _onConnection(next),
    );
  }

  @override
  void dispose() {
    _connection?.close();
    _connectivity.unwatch();
    super.dispose();
  }

  @override
  Future<bool> ensureOnline() => requireOnline(context, ref);

  void _onConnection(ConnectionMonitor monitor) {
    if (!monitor.isOffline ||
        !mounted ||
        stage != PlayStage.play ||
        connectionOverlayOpen) {
      return;
    }
    unawaited(_lost());
  }

  Future<void> _lost() async {
    await controller.flush();
    if (!mounted) return;
    final resumed = await showConnectionOverlay(
      context,
      ref,
      leaveLabel: 'HOME',
    );
    if (!resumed && mounted) exit();
  }
}
