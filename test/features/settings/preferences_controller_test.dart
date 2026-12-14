import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/services/storage/settings_storage.dart';

import '../../helpers/fake_settings_storage.dart';

ProviderContainer _container(
  FakeSettingsStorage storage, {
  SigFeedbackLive? live,
}) {
  final container = ProviderContainer(
    overrides: [
      settingsStorageProvider.overrideWithValue(storage),
      if (live != null) feedbackOutputProvider.overrideWithValue(live),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('PreferencesController', () {
    test('defaults: sound and haptics on, reduced motion off', () {
      final c = _container(FakeSettingsStorage());
      expect(c.read(preferencesControllerProvider), const GamePreferences());
    });

    test('restores stored values and ignores unknown ones', () {
      final c = _container(
        FakeSettingsStorage({
          PreferencesController.soundKey: 'false',
          PreferencesController.hapticsKey: 'maybe',
          PreferencesController.reducedMotionKey: 'true',
        }),
      );
      expect(
        c.read(preferencesControllerProvider),
        const GamePreferences(sound: false, reducedMotion: true),
      );
    });

    test('each change is applied and persisted', () async {
      final storage = FakeSettingsStorage();
      final c = _container(storage);
      c.read(preferencesControllerProvider.notifier)
        ..setSound(false)
        ..setHaptics(false)
        ..setReducedMotion(true);
      await Future<void>.delayed(Duration.zero);
      expect(
        c.read(preferencesControllerProvider),
        const GamePreferences(
          sound: false,
          haptics: false,
          reducedMotion: true,
        ),
      );
      expect(storage.values, {
        PreferencesController.soundKey: 'false',
        PreferencesController.hapticsKey: 'false',
        PreferencesController.reducedMotionKey: 'true',
      });
    });

    test('music is on by default and independent of sound effects', () async {
      final storage = FakeSettingsStorage({
        PreferencesController.soundKey: 'false',
      });
      final c = _container(storage);
      expect(c.read(preferencesControllerProvider).music, isTrue);
      c.read(preferencesControllerProvider.notifier).setMusic(false);
      await Future<void>.delayed(Duration.zero);
      final prefs = c.read(preferencesControllerProvider);
      expect((prefs.music, prefs.sound, prefs.haptics), (false, false, true));
      expect(storage.values[PreferencesController.musicKey], 'false');
      // A fresh session restores it.
      final again = _container(storage);
      expect(again.read(preferencesControllerProvider).music, isFalse);
    });

    test('a failed write keeps the choice for the session', () async {
      final storage = FakeSettingsStorage()..failWrites = true;
      final c = _container(storage);
      c.read(preferencesControllerProvider.notifier).setSound(false);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(preferencesControllerProvider).sound, isFalse);
      expect(storage.values, isEmpty);
    });
  });

  group('ThemeModeController.select', () {
    test('applies and persists light, dark and system', () async {
      final storage = FakeSettingsStorage();
      final c = _container(storage);
      for (final mode in [ThemeMode.light, ThemeMode.dark, ThemeMode.system]) {
        c.read(themeModeControllerProvider.notifier).select(mode);
        await Future<void>.delayed(Duration.zero);
        expect(c.read(themeModeControllerProvider), mode);
        expect(storage.values[ThemeModeController.storageKey], mode.name);
      }
    });
  });

  group('feedbackProvider', () {
    test('is silent when no output is wired (tests, tools)', () {
      final c = _container(FakeSettingsStorage());
      expect(c.read(feedbackProvider), isA<SigFeedbackSilent>());
    });

    test('follows the sound and haptics preferences as they change', () async {
      final sounds = <SigSound>[];
      final haptics = <SigHaptic>[];
      final live = SigFeedbackLive(
        audio: (s) async => sounds.add(s),
        haptic: (h) async => haptics.add(h),
      );
      final c = _container(
        FakeSettingsStorage({PreferencesController.soundKey: 'false'}),
        live: live,
      );
      final feedback = c.read(feedbackProvider);
      expect(live.sound, isFalse, reason: 'stored preference applied');
      feedback.play(SigSound.deviceOn);
      expect(sounds, isEmpty);
      expect(haptics, isNotEmpty, reason: 'haptics still on');

      c.read(preferencesControllerProvider.notifier)
        ..setSound(true)
        ..setHaptics(false);
      haptics.clear();
      expect(live.sound, isTrue);
      expect(live.haptics, isFalse);
      feedback.play(SigSound.victory);
      expect(sounds, [SigSound.victory]);
      expect(haptics, isEmpty);
    });
  });
}
