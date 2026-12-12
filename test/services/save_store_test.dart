import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/services/storage/save_store.dart';

void main() {
  late Directory dir;
  late FileSaveStore store;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('snap_save_');
    store = FileSaveStore(dir);
  });

  tearDown(() => dir.deleteSync(recursive: true));

  File file(String name) => File('${dir.path}/$name');

  test('an empty directory has no saves', () async {
    expect(await store.readPrimary(), isNull);
    expect(await store.readBackup(), isNull);
    expect(await store.quarantine(nowMs: 1), isNull);
  });

  test('writes replace the save and keep the previous one as backup', () async {
    await store.write('one');
    expect(await store.readPrimary(), 'one');
    expect(await store.readBackup(), isNull);
    await store.write('two');
    await store.write('three');
    expect(await store.readPrimary(), 'three');
    expect(await store.readBackup(), 'two');
    expect(file('save.json.tmp').existsSync(), isFalse);
  });

  test('creates a missing directory', () async {
    final nested = FileSaveStore(Directory('${dir.path}/a/b'));
    await nested.write('x');
    expect(await nested.readPrimary(), 'x');
  });

  test('a crash before the rename leaves the old save intact', () async {
    await store.write('good');
    // Simulate an interrupted write: the temp file exists, nothing renamed.
    file('save.json.tmp').writeAsStringSync('{"half": ');
    expect(await store.readPrimary(), 'good');
    await store.write('next');
    expect(await store.readPrimary(), 'next');
    expect(await store.readBackup(), 'good');
  });

  test(
    'a crash between the renames leaves the previous save as backup',
    () async {
      await store.write('old');
      await store.write('good');
      // The current save was moved to .bak; the new temp file never landed.
      file('save.json').renameSync(file('save.json.bak').path);
      expect(await store.readPrimary(), isNull);
      expect(await store.readBackup(), 'good');
    },
  );

  test('quarantine moves an unreadable save aside', () async {
    await store.write('garbage');
    final kept = await store.quarantine(nowMs: 42);
    expect(kept, endsWith('save.json.corrupt-42'));
    expect(File(kept!).readAsStringSync(), 'garbage');
    expect(await store.readPrimary(), isNull);
  });
}
