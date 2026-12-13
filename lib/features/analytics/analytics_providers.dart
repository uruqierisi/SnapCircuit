import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/game/analytics/analytics_event.dart';
import 'package:snap_circuit/game/analytics/analytics_tracker.dart';
import 'package:snap_circuit/services/analytics/analytics_sink.dart';

/// The measurement sink; [NoAnalytics] unless the composition root
/// installs local diagnostics (debug builds).
final analyticsProvider = Provider<AnalyticsSink>((_) => const NoAnalytics());

/// Records one event (a no-op in release).
void track(
  WidgetRef ref,
  String name, [
  Map<String, Object> params = const {},
]) => ref.read(analyticsProvider).record(AnalyticsEvent(name, params));

/// Watches the saved player state and the app lifecycle, and records
/// what happened (Phase 13, D-069): gameplay events derived from state
/// transitions, app launch, and session length. Kept alive by the app.
final analyticsObserverProvider = Provider<void>((ref) {
  final sink = ref.read(analyticsProvider);
  final clock = ref.read(clockProvider);
  final tracker = AnalyticsTracker();
  sink.record(AnalyticsEvent('app_launch'));
  ref.listen(playerControllerProvider, (previous, next) {
    final after = next.value?.player;
    if (after == null) return;
    tracker.observe(previous?.value?.player, after).forEach(sink.record);
  });

  var sessionStart = clock();
  void endSession() {
    final seconds = ((clock() - sessionStart) / 1000).round();
    if (seconds > 0) {
      sink.record(AnalyticsEvent('session_end', {'seconds': seconds}));
    }
  }

  final lifecycle = AppLifecycleListener(
    onHide: endSession,
    onShow: () => sessionStart = clock(),
  );
  ref.onDispose(lifecycle.dispose);
});
