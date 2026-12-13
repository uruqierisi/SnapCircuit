import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/analytics/analytics_providers.dart';
import 'package:snap_circuit/services/analytics/analytics_sink.dart'
    show LocalDiagnostics;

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
}
