import 'dart:io';

/// Raw storage for the save document (TDD §7). Features use
/// `SaveRepository`, never this interface directly.
abstract interface class SaveStore {
  /// The current save, or null when none exists.
  Future<String?> readPrimary();

  /// The previous good save, or null.
  Future<String?> readBackup();

  /// Replaces the save atomically and keeps the previous one as backup.
  Future<void> write(String text);

  /// Moves an unreadable primary save aside for diagnosis and returns where
  /// it went, or null when there was nothing to move.
  Future<String?> quarantine({required int nowMs});
}

/// [SaveStore] on the local file system.
///
/// A write goes to `<name>.tmp` and is flushed. Then the current file
/// becomes `<name>.bak` and the temp file is renamed into place. A crash at
/// any point leaves either the new save, or the previous one as the backup.
final class FileSaveStore implements SaveStore {
  FileSaveStore(this.directory, {this.name = 'save.json'});

  final Directory directory;
  final String name;

  File get _primary => File('${directory.path}/$name');
  File get _backup => File('${directory.path}/$name.bak');
  File get _temp => File('${directory.path}/$name.tmp');

  @override
  Future<String?> readPrimary() => _read(_primary);

  @override
  Future<String?> readBackup() => _read(_backup);

  @override
  Future<void> write(String text) async {
    await directory.create(recursive: true);
    await _temp.writeAsString(text, flush: true);
    if (_primary.existsSync()) await _primary.rename(_backup.path);
    await _temp.rename(_primary.path);
  }

  @override
  Future<String?> quarantine({required int nowMs}) async {
    if (!_primary.existsSync()) return null;
    final target = '${directory.path}/$name.corrupt-$nowMs';
    await _primary.rename(target);
    return target;
  }

  static Future<String?> _read(File file) async =>
      file.existsSync() ? file.readAsString() : null;
}
