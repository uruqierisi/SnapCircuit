import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/board_style.dart';
import 'package:snap_circuit/game/board/circuit_board_game.dart';
import 'package:snap_circuit/game/board/device_painter.dart';
import 'package:snap_circuit/game/board/lock_painter.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

import 'board_fixtures.dart';

/// Paints every frame path (tiles idle and powered, locks, empties,
/// devices on and off) in both themes; a painter error fails the test.
void main() {
  Future<void> renderLevel(int number, BoardStyle style) async {
    var session = sessionFor(number);
    final game = CircuitBoardGame(style: style, onTileTap: (_) => null)
      ..present(session);
    final loaded = await initializeGame(() => game);
    loaded.onGameResize(Vector2(412, 560));
    void frame(double dt) {
      loaded.update(dt);
      final recorder = PictureRecorder();
      loaded.render(Canvas(recorder));
      recorder.endRecording().dispose();
    }

    frame(0);
    for (final p in witnessTaps(session, number)) {
      session = rotated(session, p);
    }
    loaded.present(session);
    for (var i = 0; i < 90; i++) {
      frame(1 / 30); // rotation, propagation, pulses
    }
    loaded.celebrate();
    frame(0.1);
    expect(loaded.power!.solved, isTrue);
  }

  for (final style in [BoardStyle.light, BoardStyle.dark]) {
    final name = style.isDark ? 'dark' : 'light';
    for (final n in [1, 16, 36, 50, 100]) {
      test('level $n renders in $name through a full solve', () async {
        await renderLevel(n, style);
      });
    }

    test('every device and the source paint in $name, on and off', () {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      for (final art in [
        const SourceArt(),
        for (final k in DeviceKind.values) DeviceArt(k),
      ]) {
        for (final level in [0.0, 0.5, 1.0]) {
          DevicePainter.paint(
            canvas,
            48,
            art,
            style: style,
            channel: 1,
            pose: DevicePose(
              level: level,
              time: 0.3,
              spin: level,
              wrong: level == 0.5,
              celebrate: level,
            ),
          );
        }
      }
      LockPainter.paint(canvas, 60, style);
      recorder.endRecording().dispose();
    });
  }
}
