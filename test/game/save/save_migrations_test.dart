import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/save/save_format_exception.dart';
import 'package:snap_circuit/game/save/save_migrations.dart';

void main() {
  test('the current version passes through unchanged', () {
    final json = <String, Object?>{'saveVersion': currentSaveVersion, 'a': 1};
    expect(migrateSave(json), json);
    expect(saveMigrations, isEmpty, reason: 'v1 has no predecessors yet');
  });

  test('migrations run in order and stamp each version', () {
    final calls = <int>[];
    final migrations = <int, SaveMigration>{
      1: (j) {
        calls.add(1);
        return {...j, 'coins': j['gold']}..remove('gold');
      },
      2: (j) {
        calls.add(2);
        return {...j, 'lives': 5};
      },
    };
    final upgraded = migrateSave(
      {'saveVersion': 1, 'gold': 7},
      target: 3,
      migrations: migrations,
    );
    expect(calls, [1, 2]);
    expect(upgraded, {'saveVersion': 3, 'coins': 7, 'lives': 5});
  });

  test('a missing step, a future or an invalid version fails clearly', () {
    expect(
      () => migrateSave({'saveVersion': 1}, target: 2, migrations: const {}),
      throwsA(isA<SaveFormatException>()),
    );
    expect(
      () => migrateSave({'saveVersion': 2}),
      throwsA(isA<SaveFormatException>()),
    );
    expect(
      () => migrateSave({'saveVersion': 0}),
      throwsA(isA<SaveFormatException>()),
    );
    expect(() => migrateSave({}), throwsA(isA<SaveFormatException>()));
  });
}
