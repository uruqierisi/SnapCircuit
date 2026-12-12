import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';
import 'package:snap_circuit/services/storage/settings_storage.dart';

import '../../helpers/fake_settings_storage.dart';

ProviderContainer _container(FakeSettingsStorage storage) {
  final container = ProviderContainer(
    overrides: [settingsStorageProvider.overrideWithValue(storage)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('ThemeModeController', () {
    test('defaults to system when nothing is stored', () {
      final container = _container(FakeSettingsStorage());

      expect(container.read(themeModeControllerProvider), ThemeMode.system);
    });

    test('restores a previously stored mode', () {
      final container = _container(
        FakeSettingsStorage({ThemeModeController.storageKey: 'dark'}),
      );

      expect(container.read(themeModeControllerProvider), ThemeMode.dark);
    });

    test('falls back to system for an unrecognised stored value', () {
      final container = _container(
        FakeSettingsStorage({ThemeModeController.storageKey: 'neon'}),
      );

      expect(container.read(themeModeControllerProvider), ThemeMode.system);
    });

    test(
      'toggle from light brightness switches to dark and persists',
      () async {
        final storage = FakeSettingsStorage();
        final container = _container(storage);

        container
            .read(themeModeControllerProvider.notifier)
            .toggle(Brightness.light);
        await Future<void>.delayed(Duration.zero);

        expect(container.read(themeModeControllerProvider), ThemeMode.dark);
        expect(storage.values[ThemeModeController.storageKey], 'dark');
      },
    );

    test('toggle from dark brightness switches to light', () async {
      final storage = FakeSettingsStorage();
      final container = _container(storage);

      container
          .read(themeModeControllerProvider.notifier)
          .toggle(Brightness.dark);
      await Future<void>.delayed(Duration.zero);

      expect(container.read(themeModeControllerProvider), ThemeMode.light);
      expect(storage.values[ThemeModeController.storageKey], 'light');
    });

    test('a failed write still applies the mode for the session', () async {
      final storage = FakeSettingsStorage()..failWrites = true;
      final container = _container(storage);

      container
          .read(themeModeControllerProvider.notifier)
          .toggle(Brightness.light);
      await Future<void>.delayed(Duration.zero);

      expect(container.read(themeModeControllerProvider), ThemeMode.dark);
      expect(storage.values, isEmpty);
    });
  });
}
