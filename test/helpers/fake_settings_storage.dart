import 'package:snap_circuit/services/storage/settings_storage.dart';

/// In-memory [SettingsStorage] for tests.
class FakeSettingsStorage implements SettingsStorage {
  FakeSettingsStorage([Map<String, String>? initial]) : _values = {...?initial};

  final Map<String, String> _values;

  /// When true, writes throw [StorageWriteException].
  bool failWrites = false;

  Map<String, String> get values => Map.unmodifiable(_values);

  @override
  String? readString(String key) => _values[key];

  @override
  Future<void> writeString(String key, String value) async {
    if (failWrites) throw StorageWriteException(key);
    _values[key] = value;
  }
}
