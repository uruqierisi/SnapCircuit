import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/levels/difficulty.dart';
import 'package:snap_circuit/game/levels/difficulty_metrics.dart';
import 'package:snap_circuit/game/levels/level_definition.dart';
import 'package:snap_circuit/game/levels/star_thresholds.dart';
import 'package:snap_circuit/game/solver/solve_result.dart';

/// Thrown when level data does not match the schema. [path] locates the
/// offending value, e.g. `levels[3].sources[0].side`.
final class LevelFormatException implements Exception {
  const LevelFormatException(this.path, this.message);

  final String path;
  final String message;

  @override
  String toString() => 'LevelFormatException at $path: $message';
}

/// Strict JSON mapping for [LevelDefinition] (schema version 1, TDD §3).
///
/// Every key is required (nullable ones may be null) and unknown keys are
/// rejected, so typos never silently change a level.
abstract final class LevelCodec {
  static final _tileToken = RegExp(r'^([SCTXE])([0-3])(L?)$');

  static Map<String, Object?> encode(LevelDefinition level) => {
    'id': level.id,
    'number': level.number,
    'origin': level.origin.name,
    'seed': level.seed,
    'generatorVersion': level.generatorVersion,
    'difficulty': level.difficulty.name,
    'tutorial': level.tutorial,
    'rows': level.rows,
    'cols': level.cols,
    'tiles': _encodeTiles(level.puzzle.board),
    'sources': [
      for (final s in level.puzzle.sources)
        {'id': s.id, ..._encodeAnchor(s.anchor), 'channel': s.channel.value},
    ],
    'receivers': [
      for (final r in level.puzzle.receivers)
        {
          'id': r.id,
          'kind': r.kind.name,
          ..._encodeAnchor(r.anchor),
          'channel': r.channel.value,
          'required': r.required,
        },
    ],
    'objectives': const <Object?>[],
    'disabledBoosters': [
      for (final b in BoosterType.values)
        if (level.disabledBoosters.contains(b)) b.code,
    ],
    'moveBudget': level.moveBudget,
    'stars': {'three': level.stars.three, 'two': level.stars.two},
    'solution': {
      'tiles': _encodeTiles(level.solution.board),
      'cost': level.solution.cost,
      'costIsProvenMinimum': level.solution.costIsProvenMinimum,
    },
    'metrics': level.metrics.toJson(),
    'validation': {
      'solverVersion': level.validation.solverVersion,
      'solverStatus': level.validation.solverStatus,
      'solverNodes': level.validation.solverNodes,
    },
  };

  /// Decodes one level. Throws a [LevelFormatException] on any schema error.
  static LevelDefinition decode(Object? json, [String path = 'level']) {
    final r = _Obj(json, path, const {
      'id',
      'number',
      'origin',
      'seed',
      'generatorVersion',
      'difficulty',
      'tutorial',
      'rows',
      'cols',
      'tiles',
      'sources',
      'receivers',
      'objectives',
      'disabledBoosters',
      'moveBudget',
      'stars',
      'solution',
      'metrics',
      'validation',
    });
    final rows = r.integer('rows', min: 1, max: 16);
    final cols = r.integer('cols', min: 1, max: 16);
    final board = _decodeTiles(r.list('tiles'), '$path.tiles', rows, cols);
    final sources = [
      for (final (i, item) in r.list('sources').indexed)
        _decodeSource(item, '$path.sources[$i]'),
    ];
    final receivers = [
      for (final (i, item) in r.list('receivers').indexed)
        _decodeReceiver(item, '$path.receivers[$i]'),
    ];
    final CircuitPuzzle puzzle;
    try {
      puzzle = CircuitPuzzle(
        board: board,
        sources: sources,
        receivers: receivers,
      );
    } on InvalidPuzzleException catch (e) {
      throw LevelFormatException(path, e.issues.join('; '));
    }
    if (r.list('objectives').isNotEmpty) {
      throw LevelFormatException(
        '$path.objectives',
        'objectives are reserved; schema v1 supports none',
      );
    }
    final disabled = <BoosterType>{};
    for (final (i, item) in r.list('disabledBoosters').indexed) {
      final code = _string(item, '$path.disabledBoosters[$i]');
      final booster = _parse(
        () => BoosterType.fromCode(code),
        '$path.disabledBoosters[$i]',
      );
      if (!disabled.add(booster)) {
        throw LevelFormatException('$path.disabledBoosters', 'duplicate $code');
      }
    }
    final stars = r.object('stars', const {'three', 'two'});
    final solution = r.object('solution', const {
      'tiles',
      'cost',
      'costIsProvenMinimum',
    });
    final metrics = r.object('metrics', const {
      'solutionCost',
      'rotatableTiles',
      'misorientedCircuitTiles',
      'circuitTiles',
      'junctions',
      'lockedTiles',
      'emptyCells',
      'receivers',
      'channels',
    });
    final validation = r.object('validation', const {
      'solverVersion',
      'solverStatus',
      'solverNodes',
    });
    final id = r.string('id');
    if (!RegExp(r'^[a-z0-9_]{1,32}$').hasMatch(id)) {
      throw LevelFormatException('$path.id', 'must match [a-z0-9_]{1,32}');
    }
    return LevelDefinition(
      id: id,
      number: r.integer('number', min: 1),
      origin: _parse(
        () => LevelOrigin.fromName(r.string('origin')),
        '$path.origin',
      ),
      seed: r.nullableInteger('seed', max: 0xFFFFFFFF),
      generatorVersion: r.nullableInteger('generatorVersion'),
      difficulty: _parse(
        () => Difficulty.fromName(r.string('difficulty')),
        '$path.difficulty',
      ),
      tutorial: r.nullableString('tutorial'),
      puzzle: puzzle,
      moveBudget: r.integer('moveBudget', min: 1),
      stars: StarThresholds(
        three: stars.integer('three', min: 0),
        two: stars.integer('two', min: 0),
      ),
      solution: LevelSolution(
        board: _decodeTiles(
          solution.list('tiles'),
          '$path.solution.tiles',
          rows,
          cols,
        ),
        cost: solution.integer('cost', min: 0),
        costIsProvenMinimum: solution.boolean('costIsProvenMinimum'),
      ),
      metrics: DifficultyMetrics(
        solutionCost: metrics.integer('solutionCost', min: 0),
        rotatableTiles: metrics.integer('rotatableTiles', min: 0),
        misorientedCircuitTiles: metrics.integer(
          'misorientedCircuitTiles',
          min: 0,
        ),
        circuitTiles: metrics.integer('circuitTiles', min: 0),
        junctions: metrics.integer('junctions', min: 0),
        lockedTiles: metrics.integer('lockedTiles', min: 0),
        emptyCells: metrics.integer('emptyCells', min: 0),
        receivers: metrics.integer('receivers', min: 0),
        channels: metrics.integer('channels', min: 0),
      ),
      validation: LevelValidationRecord(
        solverVersion: validation.integer('solverVersion', min: 0),
        solverStatus: _parse(
          () => _solverStatus(validation.string('solverStatus')),
          '$path.validation.solverStatus',
        ),
        solverNodes: validation.integer('solverNodes', min: 0),
      ),
      disabledBoosters: disabled,
    );
  }

  /// Parses a board from row strings of tile tokens such as `"S1 C0L E0"`.
  /// Throws a [LevelFormatException] on malformed rows.
  static Board boardFromRows(List<String> rows) {
    if (rows.isEmpty) throw const LevelFormatException('tiles', 'no rows');
    return _decodeTiles(
      rows,
      'tiles',
      rows.length,
      rows.first.split(' ').length,
    );
  }

  /// Row strings of tile tokens for [board] (inverse of [boardFromRows]).
  static List<String> boardToRows(Board board) => _encodeTiles(board);

  static List<String> _encodeTiles(Board board) => [
    for (var row = 0; row < board.rows; row++)
      [
        for (var col = 0; col < board.cols; col++)
          board.tileAt(GridPosition(row, col)).token,
      ].join(' '),
  ];

  static Board _decodeTiles(List<Object?> rows, String path, int r, int c) {
    if (rows.length != r) {
      throw LevelFormatException(path, 'expected $r rows, got ${rows.length}');
    }
    return Board.fromRows([
      for (final (i, line) in rows.indexed)
        _decodeRow(_string(line, '$path[$i]'), '$path[$i]', c),
    ]);
  }

  static List<Tile> _decodeRow(String line, String path, int cols) {
    final tokens = line.split(' ');
    if (tokens.length != cols) {
      throw LevelFormatException(path, 'expected $cols tiles');
    }
    return [for (final token in tokens) _decodeTile(token, path)];
  }

  /// Parses one canonical token. Non-canonical spellings such as `S3` or
  /// `X1` are rejected so files stay byte-for-byte reproducible.
  static Tile _decodeTile(String token, String path) {
    final match = _tileToken.firstMatch(token);
    if (match == null) {
      throw LevelFormatException(path, 'bad tile token "$token"');
    }
    final tile = Tile(
      TileType.fromCode(match.group(1) ?? ''),
      orientation: int.parse(match.group(2) ?? '0'),
      locked: match.group(3) == 'L',
    );
    if (tile.token != token) {
      throw LevelFormatException(
        path,
        'non-canonical tile token "$token" (use "${tile.token}")',
      );
    }
    return tile;
  }

  static Map<String, Object?> _encodeAnchor(TerminalAnchor anchor) => {
    'row': anchor.cell.row,
    'col': anchor.cell.col,
    'side': anchor.side.code,
  };

  static TerminalAnchor _decodeAnchor(_Obj r, String path) => TerminalAnchor(
    GridPosition(r.integer('row', min: 0), r.integer('col', min: 0)),
    _parse(() => Direction.fromCode(r.string('side')), '$path.side'),
  );

  static PowerSource _decodeSource(Object? json, String path) {
    final r = _Obj(json, path, const {'id', 'row', 'col', 'side', 'channel'});
    return PowerSource(
      id: r.string('id'),
      anchor: _decodeAnchor(r, path),
      channel: ChannelId(r.integer('channel', min: 0, max: 30)),
    );
  }

  static Receiver _decodeReceiver(Object? json, String path) {
    final r = _Obj(json, path, const {
      'id',
      'kind',
      'row',
      'col',
      'side',
      'channel',
      'required',
    });
    return Receiver(
      id: r.string('id'),
      kind: _parse(() => DeviceKind.fromName(r.string('kind')), '$path.kind'),
      anchor: _decodeAnchor(r, path),
      channel: ChannelId(r.integer('channel', min: 0, max: 30)),
      required: r.boolean('required'),
    );
  }

  static T _parse<T>(T Function() parse, String path) {
    try {
      return parse();
    } on FormatException catch (e) {
      throw LevelFormatException(path, e.message);
    }
  }

  static String _solverStatus(String name) {
    for (final status in SolveStatus.values) {
      if (status.name == name) return name;
    }
    throw FormatException('Unknown solver status', name);
  }

  static String _string(Object? value, String path) => value is String
      ? value
      : throw LevelFormatException(path, 'expected a string');
}

/// Typed, path-aware access to one JSON object with an exact key set.
final class _Obj {
  _Obj(Object? json, this.path, Set<String> keys)
    : _map = json is Map<String, Object?>
          ? json
          : throw LevelFormatException(path, 'expected an object') {
    for (final key in _map.keys) {
      if (!keys.contains(key)) {
        throw LevelFormatException('$path.$key', 'unknown key');
      }
    }
    for (final key in keys) {
      if (!_map.containsKey(key)) {
        throw LevelFormatException('$path.$key', 'missing key');
      }
    }
  }

  final String path;
  final Map<String, Object?> _map;

  int integer(String key, {int? min, int? max}) {
    final value = _map[key];
    if (value is! int) {
      throw LevelFormatException('$path.$key', 'expected an integer');
    }
    if ((min != null && value < min) || (max != null && value > max)) {
      throw LevelFormatException('$path.$key', 'out of range: $value');
    }
    return value;
  }

  int? nullableInteger(String key, {int min = 0, int? max}) =>
      _map[key] == null ? null : integer(key, min: min, max: max);

  String string(String key) => LevelCodec._string(_map[key], '$path.$key');

  String? nullableString(String key) => _map[key] == null ? null : string(key);

  bool boolean(String key) => switch (_map[key]) {
    final bool value => value,
    _ => throw LevelFormatException('$path.$key', 'expected a boolean'),
  };

  List<Object?> list(String key) => switch (_map[key]) {
    final List<Object?> value => value,
    _ => throw LevelFormatException('$path.$key', 'expected a list'),
  };

  _Obj object(String key, Set<String> keys) =>
      _Obj(_map[key], '$path.$key', keys);
}
