import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/app.dart';
import 'package:snap_circuit/services/storage/settings_storage.dart';

import 'fake_settings_storage.dart';

/// Pumps the full app with an in-memory settings store and lets Flame load.
Future<void> pumpSnapCircuitApp(
  WidgetTester tester, {
  required FakeSettingsStorage storage,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [settingsStorageProvider.overrideWithValue(storage)],
      child: const SnapCircuitApp(),
    ),
  );
  // Flame loads asynchronously; give it a few frames.
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// Advances time past theme animations and gesture-arena timers
/// (long-press 500 ms). Use instead of `pumpAndSettle`, which never settles
/// while a Flame game loop is running.
Future<void> pumpFrames(
  WidgetTester tester, {
  Duration total = const Duration(milliseconds: 600),
}) async {
  const frame = Duration(milliseconds: 50);
  for (var t = Duration.zero; t < total; t += frame) {
    await tester.pump(frame);
  }
}
