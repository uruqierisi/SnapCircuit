import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:snap_circuit/features/settings/game_preferences.dart';
import 'package:snap_circuit/services/storage/settings_storage.dart';

export 'package:snap_circuit/features/settings/game_preferences.dart';

/// Holds [GamePreferences] and persists each change. A failed write keeps
/// the choice for the session (non-fatal, like the theme preference).
class PreferencesController extends Notifier<GamePreferences> {
  static const String musicKey = 'settings.music';
  static const String soundKey = 'settings.sound';
  static const String hapticsKey = 'settings.haptics';
  static const String reducedMotionKey = 'settings.reduced_motion';

  @override
  GamePreferences build() {
    final storage = ref.read(settingsStorageProvider);
    bool read(String key, bool fallback) => switch (storage.readString(key)) {
      'true' => true,
      'false' => false,
      _ => fallback,
    };
    return GamePreferences(
      music: read(musicKey, true),
      sound: read(soundKey, true),
      haptics: read(hapticsKey, true),
      reducedMotion: read(reducedMotionKey, false),
    );
  }

  void setMusic(bool on) {
    state = state.copyWith(music: on);
    unawaited(_persist(musicKey, on));
  }

  void setSound(bool on) {
    state = state.copyWith(sound: on);
    unawaited(_persist(soundKey, on));
  }

  void setHaptics(bool on) {
    state = state.copyWith(haptics: on);
    unawaited(_persist(hapticsKey, on));
  }

  void setReducedMotion(bool on) {
    state = state.copyWith(reducedMotion: on);
    unawaited(_persist(reducedMotionKey, on));
  }

  Future<void> _persist(String key, bool value) async {
    try {
      await ref.read(settingsStorageProvider).writeString(key, '$value');
    } on StorageWriteException catch (e) {
      debugPrint('Preference not saved: $e');
    }
  }
}

final preferencesControllerProvider =
    NotifierProvider<PreferencesController, GamePreferences>(
      PreferencesController.new,
    );
