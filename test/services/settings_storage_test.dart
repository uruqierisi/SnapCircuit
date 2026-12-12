import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snap_circuit/services/storage/settings_storage.dart';

void main() {
  group('SharedPreferencesSettingsStorage', () {
    test('reads values already present in SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({'k': 'v'});
      final storage = SharedPreferencesSettingsStorage(
        await SharedPreferences.getInstance(),
      );

      expect(storage.readString('k'), 'v');
      expect(storage.readString('missing'), isNull);
    });

    test('writes are readable back', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = SharedPreferencesSettingsStorage(prefs);

      await storage.writeString('settings.theme_mode', 'dark');

      expect(storage.readString('settings.theme_mode'), 'dark');
      expect(prefs.getString('settings.theme_mode'), 'dark');
    });
  });

  test('settingsStorageProvider throws if not overridden', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(() => container.read(settingsStorageProvider), throwsA(anything));
  });
}
