import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/board_style.dart';
import 'package:snap_circuit/game/board/circuit_board_game.dart';
import 'package:snap_circuit/game/board/device_painter.dart';
import 'package:snap_circuit/game/board/tile_component.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/game/state/session_rejection.dart';

import 'board_fixtures.dart';

/// A board wired to a live session the way GameplayScreen wires it: every
/// tap goes to the session, the accepted state comes back via present.
class _Harness {
  _Harness(GameSession start, {bool reduceMotion = false}) : session = start {
    game = CircuitBoardGame(
      style: BoardStyle.light,
      reduceMotion: reduceMotion,
      onTileTap: (cell) {
        switch (session.rotate(cell)) {
          case SessionAccepted(session: final next):
            session = next;
            game.present(next);
            return null;
          case SessionRejected(:final reason):
            return reason;
        }
      },
    );
  }

  GameSession session;
  late final CircuitBoardGame game;
}

/// Logical and visual orientation agree (modulo full turns).
void _expectInSync(CircuitBoardGame game, GameSession session) {
  for (final entry in game.tiles.entries) {
    final tile = session.puzzle.board.tileAt(entry.key);
    if (tile.type.period == 1) continue;
    final period = tile.type.period;
    final visual = (entry.value.targetAngle / (math.pi / 2)).round();
    expect(
      visual % period,
      tile.orientation % period,
      reason: 'tile ${entry.key}',
    );
  }
}

Future<CircuitBoardGame> _load(CircuitBoardGame game, Vector2 size) async {
  final loaded = await initializeGame(() => game);
  loaded.onGameResize(size);
  return loaded;
}

Future<void> _settle(FlameGame game, {double seconds = 3}) async {
  for (var t = 0.0; t < seconds; t += 1 / 60) {
    game.update(1 / 60);
  }
}

void main() {
  final size = Vector2(412, 560);

  group('CircuitBoardGame', () {
    test('a session set before loading is shown once loaded', () async {
      final h = _Harness(sessionFor(1));
      h.game.present(h.session);
      expect(h.game.tiles, isEmpty);
      final game = await _load(h.game, size);
      expect(game.tiles, hasLength(9));
      expect(game.layout, isNotNull);
      expect(game.terminals, hasLength(2));
    });

    testWithGame<CircuitBoardGame>(
      'builds tiles, terminals and a layout for a 7×7 level',
      () => _Harness(sessionFor(100)).game,
      (game) async {
        game.present(sessionFor(100));
        await game.ready();
        final l = level(100);
        expect(game.tiles, hasLength(49));
        expect(
          game.terminals,
          hasLength(l.puzzle.sources.length + l.puzzle.receivers.length),
        );
        expect(game.layout!.tileSize, greaterThan(40));
      },
    );

    test('a tap rotates one quarter turn and stays in sync', () async {
      final h = _Harness(sessionFor(1));
      h.game.present(h.session);
      final game = await _load(h.game, size);
      await _settle(game);
      final cell = witnessTaps(h.session, 1).first;
      final before = game.tiles[cell]!.targetAngle;
      game.tapCell(cell);
      final tile = game.tiles[cell]!;
      expect(h.session.movesUsed, 1);
      expect(tile.targetAngle, closeTo(before + math.pi / 2, 1e-9));
      expect(tile.isRotating, isTrue);
      // Mid-way the angle is between, then it lands exactly on target.
      game.update(0.05);
      expect(tile.visualAngle, greaterThan(before));
      await _settle(game, seconds: 1);
      expect(tile.isRotating, isFalse);
      expect(tile.visualAngle, closeTo(tile.targetAngle, 1e-9));
      _expectInSync(game, h.session);
    });

    test('rapid taps count once each and never desync', () async {
      final h = _Harness(sessionFor(20));
      h.game.present(h.session);
      final game = await _load(h.game, size);
      final cell = game.tiles.entries
          .firstWhere(
            (e) => !e.value.tile.locked && e.value.tile.type.period == 4,
          )
          .key;
      final start = game.tiles[cell]!.targetAngle;
      for (var i = 0; i < 5; i++) {
        game
          ..tapCell(cell)
          ..update(0.01); // taps land mid-animation
      }
      expect(h.session.movesUsed, 5);
      final tile = game.tiles[cell]!;
      expect(tile.targetAngle, closeTo(start + 5 * math.pi / 2, 1e-9));
      await _settle(game, seconds: 1);
      expect(tile.visualAngle, closeTo(tile.targetAngle, 1e-9));
      _expectInSync(game, h.session);
    });

    test('a locked tile refuses without spending a move', () async {
      final h = _Harness(sessionFor(16));
      h.game.present(h.session);
      final game = await _load(h.game, size);
      final locked = game.tiles.entries.firstWhere((e) => e.value.tile.locked);
      final angle = locked.value.targetAngle;
      expect(h.game.onTileTap(locked.key), SessionRejection.tileLocked);
      game.tapCell(locked.key);
      expect(h.session.movesUsed, 0);
      expect(locked.value.targetAngle, angle);
    });

    test('reduced motion snaps rotations', () async {
      final h = _Harness(sessionFor(1), reduceMotion: true);
      h.game.present(h.session);
      final game = await _load(h.game, size);
      final cell = witnessTaps(h.session, 1).first;
      game.tapCell(cell);
      final tile = game.tiles[cell]!;
      expect(tile.isRotating, isFalse);
      expect(tile.visualAngle, closeTo(tile.targetAngle, 1e-9));
    });

    test('solving powers tiles and devices after propagation', () async {
      final h = _Harness(sessionFor(20));
      h.game.present(h.session);
      final game = await _load(h.game, size);
      for (final p in witnessTaps(h.session, 20)) {
        game.tapCell(p);
      }
      expect(game.power!.solved, isTrue);
      final devices = game.terminals.where((t) => t.art is DeviceArt);
      // Propagation is staggered: nothing has lit up instantly.
      expect(devices.every((t) => t.powerLevel < 1), isTrue);
      await _settle(game, seconds: 4);
      expect(devices.every((t) => t.isOn && t.powerLevel == 1), isTrue);
      final powered = game.tiles.values.where((t) => t.power.isPowered);
      expect(powered, isNotEmpty);
      expect(powered.every((t) => t.powerLevel == 1), isTrue);
      game.celebrate();
      _expectInSync(game, h.session);
    });

    test('a new attempt rebuilds; the same attempt only animates', () async {
      final h = _Harness(sessionFor(1));
      h.game.present(h.session);
      final game = await _load(h.game, size);
      final first = game.tiles.values.first;
      game.present(h.session);
      expect(game.tiles.values.first, same(first));
      game.present(sessionFor(2, attemptId: 'a2'));
      await game.ready();
      expect(game.tiles.values.first, isNot(same(first)));
    });

    test('style and motion changes reach every component', () async {
      final h = _Harness(sessionFor(10));
      h.game.present(h.session);
      final game = await _load(h.game, size);
      game
        ..style = BoardStyle.dark
        ..reduceMotion = true;
      final cell = witnessTaps(h.session, 10).first;
      game.tapCell(cell);
      expect(game.tiles[cell]!.isRotating, isFalse);
      expect(TileMotion.resolve(reduceMotion: true).rotate, Duration.zero);
    });
  });
}
