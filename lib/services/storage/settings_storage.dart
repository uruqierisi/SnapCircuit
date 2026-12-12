import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Key/value storage for lightweight user settings.
///
/// Features depend on this interface, never on SharedPreferences directly,
/// so the backing store can be swapped and tests can use an in-memory fake.
abstract interface class SettingsStorage {
  String? readString(String key);

  Future<void> writeString(String key, String value);
}

/// [SettingsStorage] backed by SharedPreferences (local, offline, no sync).
class SharedPreferencesSettingsStorage implements SettingsStorage {
  const SharedPreferencesSettingsStorage(this._prefs);

  final SharedPreferences _prefs;

  @override
  String? readString(String key) => _prefs.getString(key);

  @override
  Future<void> writeString(String key, String value) async {
    final saved = await _prefs.setString(key, value);
    if (!saved) {
      throw StorageWriteException(key);
    }
  }
}

/// Thrown when the platform store reports a failed write.
class StorageWriteException implements Exception {
  const StorageWriteException(this.key);

  final String key;

  @override
  String toString() => 'StorageWriteException: failed to persist "$key"';
}

/// Must be overridden at the composition root (see `main.dart`).
final settingsStorageProvider = Provider<SettingsStorage>(
  (ref) => throw UnimplementedError(
    'settingsStorageProvider must be overridden in ProviderScope',
  ),
);
