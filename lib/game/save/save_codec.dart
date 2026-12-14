import 'dart:convert';

import 'package:snap_circuit/game/ads/ad_state.dart';
import 'package:snap_circuit/game/boosters/booster_inventory.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/daily/daily_challenge.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/events/events_state.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/levels/levels.dart';
import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/game/progression/player_profile.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/progression/rewards_state.dart';
import 'package:snap_circuit/game/purchases/purchase_ledger.dart';
import 'package:snap_circuit/game/save/celebrated_codec.dart';
import 'package:snap_circuit/game/save/save_format_exception.dart';
import 'package:snap_circuit/game/save/save_migrations.dart';
import 'package:snap_circuit/game/solver/rotation_cost.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/game/state/history_entry.dart';
import 'package:snap_circuit/game/state/session_phase.dart';

/// A decoded save. [discardedAttempt] is true when the saved attempt no
/// longer matched its level (e.g. the campaign changed) and was dropped.
typedef LoadedSave = ({PlayerState state, bool discardedAttempt});

/// JSON mapping of [PlayerState] (save document v1, TDD §7).
abstract final class SaveCodec {
  static String encodeText(PlayerState state) => jsonEncode(encode(state));

  static Map<String, Object?> encode(PlayerState state) => {
    'saveVersion': currentSaveVersion,
    'progress': state.progress.toJson(),
    'wallet': state.wallet.toJson(),
    'lives': state.lives.toJson(),
    'inventory': state.inventory.toJson(),
    'profile': state.profile.toJson(),
    'daily': state.daily.toJson(),
    'events': state.events.toJson(),
    'ads': state.ads.toJson(),
    'celebrated': state.celebrated.toList()..sort(),
    'purchases': state.purchases.toJson(),
    'rewards': state.rewards.toJson(),
    'active': switch (state.active) {
      final session? => _encodeSession(session),
      null => null,
    },
  };

  /// Parses save text. Throws a [SaveFormatException] if it is unreadable.
  static LoadedSave decodeText(String text, Campaign campaign) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException catch (e) {
      throw SaveFormatException('save', 'invalid JSON: ${e.message}');
    }
    return decode(json, campaign);
  }

  static LoadedSave decode(Object? json, Campaign campaign) {
    if (json is! Map<String, Object?>) {
      throw const SaveFormatException('save', 'expected an object');
    }
    final r = _Reader(migrateSave(json), 'save', const {
      'saveVersion',
      'progress',
      'wallet',
      'lives',
      'inventory',
      'profile',
      'daily',
      'events',
      'ads',
      'celebrated',
      'purchases',
      'rewards',
      'active',
    });
    final p = r.object('progress', const {
      'unlockedLevel',
      'bestStars',
      'attemptCounter',
    });
    final w = r.object('wallet', const {'balance', 'appliedIds'});
    final l = r.object('lives', const {'count', 'regenAnchorMs'});
    final stars = p.map('bestStars');
    final progress = _guard('save.progress', () {
      final unlocked = p.integer('unlockedLevel', min: 1);
      final best = {
        for (final key in stars.keys)
          key: _Reader.toInt(stars[key], 'save.progress.bestStars.$key'),
      };
      return ProgressState(
        unlockedLevel: _reachable(unlocked, best, campaign.length),
        bestStars: best,
        attemptCounter: p.integer('attemptCounter', min: 0),
      );
    });
    final wallet = _guard(
      'save.wallet',
      () => Wallet(
        balance: w.integer('balance', min: 0),
        appliedIds: [
          for (final (i, id) in w.list('appliedIds').indexed)
            _Reader.toText(id, 'save.wallet.appliedIds[$i]'),
        ],
      ),
    );
    final lives = LivesState(
      count: l.integer('count', min: 0, max: 99),
      regenAnchorMs: l.nullableInteger('regenAnchorMs'),
    );
    final inventory = _guardFormat(
      'save.inventory',
      () => BoosterInventory.fromJson(r.map('inventory')),
    );
    final profile = _guardFormat(
      'save.profile',
      () => PlayerProfile.fromJson(r.map('profile')),
    );
    final daily = _guardFormat(
      'save.daily',
      () => DailyState.fromJson(r.map('daily')),
    );
    final events = _guardFormat(
      'save.events',
      () => EventsState.fromJson(r.map('events')),
    );
    final ads = _guardFormat('save.ads', () => AdState.fromJson(r.map('ads')));
    final celebrated = decodeCelebrated(
      r.raw('celebrated'),
      progress,
      campaign,
      events,
    );
    final purchases = _guardFormat(
      'save.purchases',
      () => PurchaseLedger.fromJson(r.map('purchases')),
    );
    final rewards = _guardFormat(
      'save.rewards',
      () => RewardsState.fromJson(r.map('rewards')),
    );
    final active = r.raw('active');
    final session = active == null ? null : _decodeSession(active, campaign);
    return (
      state: PlayerState(
        progress: progress,
        wallet: wallet,
        lives: lives,
        active: session,
        inventory: inventory,
        profile: profile,
        daily: daily,
        events: events,
        ads: ads,
        celebrated: celebrated,
        purchases: purchases,
        rewards: rewards,
      ),
      discardedAttempt: active != null && session == null,
    );
  }

  static Map<String, Object?> _encodeSession(GameSession s) => {
    'levelId': s.levelId,
    'attemptId': s.attemptId,
    'tiles': LevelCodec.boardToRows(s.puzzle.board),
    'moveBudget': s.moveBudget,
    'movesUsed': s.movesUsed,
    'phase': s.phase.code,
    'wonStars': switch (s.phase) {
      Won(:final stars) => stars,
      _ => null,
    },
    'meaningfulAction': s.meaningfulAction,
    'freeTurnArmed': s.freeTurnArmed,
    'undosUsed': s.undosUsed,
    'shufflesUsed': s.shufflesUsed,
    'boostersUsed': s.boostersUsed,
    'history': [
      for (final entry in s.history)
        switch (entry) {
          ManualRotation(:final position, :final previous, :final charged) => {
            'type': 'rotation',
            'row': position.row,
            'col': position.col,
            'previous': previous.token,
            'charged': charged,
          },
          HistoryBarrier() => {'type': 'barrier'},
        },
    ],
  };

  /// Rebuilds the attempt, or returns null when it no longer fits its
  /// level. Malformed data still throws.
  /// The level a save may open in a campaign of [length] levels: capped
  /// at the end, and moved past levels already completed. A save from the
  /// 100-level campaign that finished level 100 stored 100 (the old cap);
  /// with a longer campaign it continues at 101 (Phase 16, D-070).
  static int _reachable(int unlocked, Map<String, int> best, int length) {
    var level = unlocked > length ? length : unlocked;
    while (level < length &&
        (best[CampaignStructure.levelId(level)] ?? 0) > 0) {
      level++;
    }
    return level;
  }

  static GameSession? _decodeSession(Object? json, Campaign campaign) {
    final r = _Reader(json, 'save.active', const {
      'levelId',
      'attemptId',
      'tiles',
      'moveBudget',
      'movesUsed',
      'phase',
      'wonStars',
      'meaningfulAction',
      'freeTurnArmed',
      'undosUsed',
      'shufflesUsed',
      'boostersUsed',
      'history',
    });
    final levelId = r.text('levelId');
    // A daily challenge is rebuilt from its date (deterministic), so an
    // attempt saved before midnight still resumes.
    final day = DailyIds.dayOf(levelId);
    final level =
        campaign.byId(levelId) ??
        (day == null ? null : DailyChallenge.build(day, campaign).level);
    if (level == null) return null;
    final Board board;
    try {
      board = LevelCodec.boardFromRows([
        for (final (i, row) in r.list('tiles').indexed)
          _Reader.toText(row, 'save.active.tiles[$i]'),
      ]);
      rotationCost(level.puzzle.board, board); // same shape, types, locks
    } on LevelFormatException {
      return null;
    } on ArgumentError {
      return null;
    }
    final history = [
      for (final (i, item) in r.list('history').indexed)
        _decodeHistory(item, 'save.active.history[$i]'),
    ];
    try {
      return GameSession.restore(
        levelId: level.id,
        attemptId: r.text('attemptId'),
        puzzle: level.puzzle.withBoard(board),
        moveBudget: r.integer('moveBudget', min: 1),
        stars: level.stars,
        movesUsed: r.integer('movesUsed', min: 0),
        phase: _decodePhase(r.text('phase'), r.nullableInteger('wonStars')),
        meaningfulAction: r.boolean('meaningfulAction'),
        freeTurnArmed: r.boolean('freeTurnArmed'),
        undosUsed: r.integer('undosUsed', min: 0),
        shufflesUsed: r.integer('shufflesUsed', min: 0),
        boostersUsed: r.integer('boostersUsed', min: 0),
        history: history,
      );
    } on ArgumentError catch (e) {
      throw SaveFormatException('save.active', '${e.message}');
    }
  }

  static SessionPhase _decodePhase(String code, int? stars) => switch (code) {
    'playing' => const Playing(),
    'paused' => const Paused(),
    'outOfMoves' => const OutOfMoves(),
    'won' when stars != null && stars >= 1 && stars <= 3 => Won(stars),
    'failed' => const Failed(),
    'abandoned' => const Abandoned(),
    _ => throw SaveFormatException('save.active.phase', 'invalid "$code"'),
  };

  static HistoryEntry _decodeHistory(Object? json, String path) {
    final type = json is Map<String, Object?> ? json['type'] : null;
    if (type == 'barrier') {
      _Reader(json, path, const {'type'});
      return const HistoryBarrier();
    }
    if (type != 'rotation') {
      throw SaveFormatException('$path.type', 'unknown entry "$type"');
    }
    final r = _Reader(json, path, const {
      'type',
      'row',
      'col',
      'previous',
      'charged',
    });
    final Tile previous;
    try {
      previous = LevelCodec.boardFromRows([r.text('previous')]).tiles.single;
    } on LevelFormatException catch (e) {
      throw SaveFormatException('$path.previous', e.message);
    }
    return ManualRotation(
      position: GridPosition(
        r.integer('row', min: 0),
        r.integer('col', min: 0),
      ),
      previous: previous,
      charged: r.boolean('charged'),
    );
  }

  static T _guardFormat<T>(String path, T Function() build) {
    try {
      return build();
    } on FormatException catch (e) {
      throw SaveFormatException(path, e.message);
    } on ArgumentError catch (e) {
      throw SaveFormatException(path, '${e.message}');
    }
  }

  static T _guard<T>(String path, T Function() build) {
    try {
      return build();
    } on ArgumentError catch (e) {
      throw SaveFormatException(path, '${e.message}');
    }
  }
}

/// Strict access to one JSON object with an exact key set.
final class _Reader {
  _Reader(Object? json, this.path, Set<String> keys)
    : _map = json is Map<String, Object?>
          ? json
          : throw SaveFormatException(path, 'expected an object') {
    for (final key in _map.keys) {
      if (!keys.contains(key)) {
        throw SaveFormatException('$path.$key', 'unknown key');
      }
    }
    for (final key in keys) {
      if (!_map.containsKey(key)) {
        throw SaveFormatException('$path.$key', 'missing key');
      }
    }
  }

  final String path;
  final Map<String, Object?> _map;

  static int toInt(Object? value, String path) =>
      value is int ? value : throw SaveFormatException(path, 'expected int');

  static String toText(Object? value, String path) => value is String
      ? value
      : throw SaveFormatException(path, 'expected a string');

  Object? raw(String key) => _map[key];

  int integer(String key, {int? min, int? max}) {
    final value = toInt(_map[key], '$path.$key');
    if ((min != null && value < min) || (max != null && value > max)) {
      throw SaveFormatException('$path.$key', 'out of range: $value');
    }
    return value;
  }

  int? nullableInteger(String key) => _map[key] == null ? null : integer(key);

  String text(String key) => toText(_map[key], '$path.$key');

  bool boolean(String key) => switch (_map[key]) {
    final bool value => value,
    _ => throw SaveFormatException('$path.$key', 'expected a boolean'),
  };

  List<Object?> list(String key) => switch (_map[key]) {
    final List<Object?> value => value,
    _ => throw SaveFormatException('$path.$key', 'expected a list'),
  };

  Map<String, Object?> map(String key) => switch (_map[key]) {
    final Map<String, Object?> value => value,
    _ => throw SaveFormatException('$path.$key', 'expected an object'),
  };

  _Reader object(String key, Set<String> keys) =>
      _Reader(_map[key], '$path.$key', keys);
}
