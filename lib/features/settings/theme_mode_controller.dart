import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:snap_circuit/services/storage/settings_storage.dart';

/// Holds the user's Light/Dark preference and persists changes.
///
/// Defaults to [ThemeMode.system] until the user makes an explicit choice.
class ThemeModeController extends Notifier<ThemeMode> {
  static const String storageKey = 'settings.theme_mode';

  @override
  ThemeMode build() {
    final stored = ref.read(settingsStorageProvider).readString(storageKey);
    return _decode(stored);
  }

  /// Switches to the opposite of the currently *displayed* brightness, so a
  /// user on [ThemeMode.system] always sees the theme change on first tap.
  void toggle(Brightness currentBrightness) {
    final next = currentBrightness == Brightness.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    state = next;
    unawaited(_persist(next));
  }

  /// Applies an explicit choice: Light, Dark or System.
  void select(ThemeMode mode) {
    if (mode == state) return;
    state = mode;
    unawaited(_persist(mode));
  }

  Future<void> _persist(ThemeMode mode) async {
    try {
      await ref
          .read(settingsStorageProvider)
          .writeString(storageKey, mode.name);
    } on StorageWriteException catch (e) {
      // Non-fatal: the choice still applies for this session.
      debugPrint('Theme preference not saved: $e');
    }
  }

  static ThemeMode _decode(String? value) => ThemeMode.values.firstWhere(
    (mode) => mode.name == value,
    orElse: () => ThemeMode.system,
  );
}

final themeModeControllerProvider =
    NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);
