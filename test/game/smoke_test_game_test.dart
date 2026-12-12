import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/engine/smoke_test_game.dart';

SmokeTestGame _createGame() =>
    SmokeTestGame(tileColor: const Color(0xFF00B8D4));

void main() {
  group('SmokeTestGame', () {
    testWithGame<SmokeTestGame>(
      'loads a single centred probe tile',
      _createGame,
      (game) async {
        final tile = game.tile;

        expect(tile, isNotNull);
        expect(game.children.whereType<SmokeProbeTile>(), hasLength(1));
        expect(tile!.isMounted, isTrue);
        expect(tile.position, game.size / 2);
        expect(tile.size, Vector2.all(SmokeTestGame.tileSize));
      },
    );

    testWithGame<SmokeTestGame>(
      'tapping the tile rotates it a quarter turn and counts the tap',
      _createGame,
      (game) async {
        final tile = game.tile!;

        tile.onTapDown(createTapDownEvents(game: game));
        expect(game.tapCount.value, 1);
        expect(tile.angle, closeTo(math.pi / 2, 1e-9));

        for (var i = 0; i < 3; i++) {
          tile.onTapDown(createTapDownEvents(game: game));
        }
        expect(game.tapCount.value, 4);
        expect(tile.angle, closeTo(0, 1e-9));
      },
    );

    testWithGame<SmokeTestGame>(
      'keeps the tile centred after a resize',
      _createGame,
      (game) async {
        game.onGameResize(Vector2(300, 600));

        expect(game.tile!.position, Vector2(150, 300));
      },
    );

    testWithGame<SmokeTestGame>(
      'updateTileColor recolours the probe',
      _createGame,
      (game) async {
        const color = Color(0xFFFF00FF);
        game.updateTileColor(color);

        expect(game.tile!.paint.color, color);
      },
    );

    test('background is transparent so the Flutter theme shows through', () {
      expect(_createGame().backgroundColor().a, 0);
    });
  });
}
