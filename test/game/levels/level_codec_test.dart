import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/levels/levels.dart';

import 'level_fixtures.dart';

void main() {
  /// Deep, mutable copy of the sample level's JSON.
  Map<String, Object?> json() =>
      jsonDecode(jsonEncode(levelJson())) as Map<String, Object?>;

  Matcher failsAt(String path) =>
      throwsA(isA<LevelFormatException>().having((e) => e.path, 'path', path));

  test('encode then decode is lossless', () {
    final level = relevel(
      sampleLevel(),
      disabledBoosters: {BoosterType.shuffle, BoosterType.hammer},
    );
    final decoded = LevelCodec.decode(
      jsonDecode(jsonEncode(LevelCodec.encode(level))),
    );
    expect(LevelCodec.encode(decoded), LevelCodec.encode(level));
    expect(decoded.puzzle, level.puzzle);
    expect(decoded.solution.board, level.solution.board);
    expect(decoded.metrics, level.metrics);
    expect(decoded.stars, level.stars);
    expect(decoded.disabledBoosters, level.disabledBoosters);
    expect(decoded.toString(), contains('c008'));
    expect(LevelValidator.validate(decoded), isEmpty);
  });

  test('board rows round-trip through tokens', () {
    final board = sampleLevel().puzzle.board;
    expect(LevelCodec.boardFromRows(LevelCodec.boardToRows(board)), board);
    expect(
      () => LevelCodec.boardFromRows(const []),
      throwsA(isA<LevelFormatException>()),
    );
  });

  group('rejects', () {
    void expectRejected(
      void Function(Map<String, Object?> j) corrupt,
      String path,
    ) {
      final j = json();
      corrupt(j);
      expect(() => LevelCodec.decode(j), failsAt(path));
    }

    Map<String, Object?> first(Map<String, Object?> j, String key) =>
        (j[key]! as List<Object?>).first! as Map<String, Object?>;

    test('a non-object level', () {
      expect(() => LevelCodec.decode([]), failsAt('level'));
    });

    test('unknown and missing keys', () {
      expectRejected((j) => j['colour'] = 'red', 'level.colour');
      expectRejected((j) => j.remove('moveBudget'), 'level.moveBudget');
      expectRejected(
        (j) => first(j, 'sources')['power'] = 3,
        'level.sources[0].power',
      );
      expectRejected(
        (j) => (j['stars']! as Map<String, Object?>).remove('two'),
        'level.stars.two',
      );
    });

    test('wrong value types', () {
      expectRejected((j) => j['number'] = '8', 'level.number');
      expectRejected((j) => j['id'] = 8, 'level.id');
      expectRejected((j) => j['tiles'] = 'S1', 'level.tiles');
      expectRejected(
        (j) => first(j, 'receivers')['required'] = 'yes',
        'level.receivers[0].required',
      );
      expectRejected(
        (j) => (j['tiles']! as List<Object?>)[0] = 7,
        'level.tiles[0]',
      );
    });

    test('out-of-range numbers', () {
      expectRejected((j) => j['rows'] = 0, 'level.rows');
      expectRejected((j) => j['cols'] = 17, 'level.cols');
      expectRejected((j) => j['moveBudget'] = 0, 'level.moveBudget');
      expectRejected((j) => j['number'] = 0, 'level.number');
      expectRejected(
        (j) => first(j, 'sources')['channel'] = 32,
        'level.sources[0].channel',
      );
    });

    test('bad ids and enum names', () {
      expectRejected((j) => j['id'] = 'Level 8', 'level.id');
      expectRejected((j) => j['difficulty'] = 'insane', 'level.difficulty');
      expectRejected((j) => j['origin'] = 'imported', 'level.origin');
      expectRejected(
        (j) => first(j, 'sources')['side'] = 'X',
        'level.sources[0].side',
      );
      expectRejected(
        (j) => first(j, 'receivers')['kind'] = 'toaster',
        'level.receivers[0].kind',
      );
      expectRejected(
        (j) => j['disabledBoosters'] = ['bomb'],
        'level.disabledBoosters[0]',
      );
      expectRejected(
        (j) => j['disabledBoosters'] = ['hint', 'hint'],
        'level.disabledBoosters',
      );
    });

    test('malformed boards', () {
      expectRejected(
        (j) => (j['tiles']! as List<Object?>).removeLast(),
        'level.tiles',
      );
      expectRejected(
        (j) => (j['tiles']! as List<Object?>)[0] = 'S1 S1',
        'level.tiles[0]',
      );
      expectRejected(
        (j) => (j['tiles']! as List<Object?>)[0] = 'S1 Q0 S1',
        'level.tiles[0]',
      );
      expectRejected(
        (j) => (j['tiles']! as List<Object?>)[0] = 'S1 C4 S1',
        'level.tiles[0]',
      );
      expectRejected(
        (j) => (j['tiles']! as List<Object?>)[0] = 'S1 C0X S1',
        'level.tiles[0]',
      );
      expectRejected(
        (j) =>
            ((j['solution']! as Map<String, Object?>)['tiles']!
                    as List<Object?>)
                .removeLast(),
        'level.solution.tiles',
      );
    });

    test('terminals off the board or inside it', () {
      // Coordinates outside a 3x3 board.
      expectRejected((j) => first(j, 'sources')['row'] = 5, 'level');
      expectRejected(
        (j) => first(j, 'sources')['col'] = -1,
        'level.sources[0].col',
      );
      // (1,1) is interior: no boundary side exists there.
      expectRejected((j) {
        first(j, 'receivers')
          ..['row'] = 1
          ..['col'] = 1;
      }, 'level');
      // Two terminals on the same anchor.
      expectRejected((j) {
        final r = first(j, 'receivers');
        final s = first(j, 'sources');
        r
          ..['row'] = s['row']
          ..['col'] = s['col']
          ..['side'] = s['side'];
      }, 'level');
    });

    test('duplicate terminal ids and orphan channels', () {
      expectRejected((j) {
        final receivers = j['receivers']! as List<Object?>;
        (receivers[1]! as Map<String, Object?>)['id'] =
            (receivers[0]! as Map<String, Object?>)['id'];
      }, 'level');
      expectRejected((j) => first(j, 'receivers')['channel'] = 4, 'level');
    });

    test('non-canonical tokens, seeds and solver statuses', () {
      for (final token in ['S3', 'X1', 'E2']) {
        expectRejected(
          (j) => (j['tiles']! as List<Object?>)[0] = 'S1 $token S1',
          'level.tiles[0]',
        );
      }
      expectRejected((j) => j['seed'] = -1, 'level.seed');
      expectRejected((j) => j['seed'] = 0x100000000, 'level.seed');
      expectRejected(
        (j) => (j['validation']! as Map<String, Object?>)['solverStatus'] =
            'great',
        'level.validation.solverStatus',
      );
    });

    test('objectives, reserved for later schemas', () {
      expectRejected(
        (j) => j['objectives'] = ['collect_coins'],
        'level.objectives',
      );
    });
  });

  test('exception text names the path', () {
    expect(
      const LevelFormatException('level.rows', 'bad').toString(),
      'LevelFormatException at level.rows: bad',
    );
  });
}
