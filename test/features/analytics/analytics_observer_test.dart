import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/analytics/analytics_providers.dart';
import 'package:snap_circuit/services/analytics/analytics_sink.dart'
    show LocalDiagnostics;

import '../../helpers/fake_settings_storage.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';

void main() {
  setUpAll(loadRealFonts);

  testWidgets('the running app records launch and level start locally', (
    tester,
  ) async {
    final sink = LocalDiagnostics(now: () => 0);
    await bootToGame(
      tester,
      extra: [analyticsProvider.overrideWithValue(sink)],
    );

    expect(sink.counts['app_launch'], 1);
    expect(sink.counts['level_start'], 1);
    final start = sink.recent.lastWhere((r) => r.event.name == 'level_start');
    expect(start.event.params['level'], player(tester).active?.levelId);
    expect(start.event.params['retry'], isFalse);
  });

  testWidgets('session_end records the visible time, once per hide', (
    tester,
  ) async {
    var now = 0;
    final sink = LocalDiagnostics(now: () => now);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...appOverrides(storage: FakeSettingsStorage(), clock: () => now),
          analyticsProvider.overrideWithValue(sink),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            ref.watch(analyticsObserverProvider);
            return const SizedBox();
          },
        ),
      ),
    );
    void lifecycle(AppLifecycleState state) =>
        tester.binding.handleAppLifecycleStateChanged(state);

    now = 95 * 1000;
    lifecycle(AppLifecycleState.inactive);
    lifecycle(AppLifecycleState.hidden);
    expect(sink.counts['session_end'], 1);
    expect(
      sink.recent
          .lastWhere((r) => r.event.name == 'session_end')
          .event
          .params['seconds'],
      95,
    );

    // Back in view, a new session starts from the current time.
    lifecycle(AppLifecycleState.inactive);
    lifecycle(AppLifecycleState.resumed);
    now += 30 * 1000;
    lifecycle(AppLifecycleState.inactive);
    lifecycle(AppLifecycleState.hidden);
    expect(sink.counts['session_end'], 2);
    expect(
      sink.recent
          .lastWhere((r) => r.event.name == 'session_end')
          .event
          .params['seconds'],
      30,
    );
  });
}
