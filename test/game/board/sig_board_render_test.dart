import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/board/board_scene.dart';
import 'package:snap_circuit/game/board/sig_board_game.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';

import 'board_fixtures.dart';

/// Paints every production frame path (tiles idle and powered, locks,
/// devices on and off, the victory sweep) in both palettes; a painter
/// error fails the test. Ported from the retired Phase 5.1 renderer test.
void main() {
  Future<void> renderLevel(int number, SignaturePalette palette) async {
    var session = sessionFor(number);
    final game = SigBoardGame(
      scene: PuzzleScene(session.puzzle),
      palette: palette,
      pixelRatio: 2,
    );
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
      loaded.show(PuzzleScene(session.puzzle), turned: p);
      frame(1 / 60);
    }
    for (var i = 0; i < 90; i++) {
      frame(1 / 30); // rotation, propagation, pulses
    }
    loaded.celebrate();
    for (var i = 0; i < 20; i++) {
      frame(1 / 30);
    }
    expect(loaded.scene.analysis.isSolved, isTrue);
    expect(loaded.still, isTrue);
  }

  for (final palette in [SignaturePalette.light, SignaturePalette.darkMode]) {
    final name = palette.dark ? 'dark' : 'light';
    for (final n in [1, 10, 16, 25, 36, 50, 64, 75, 88, 100]) {
      test('level $n renders in $name through a full solve', () async {
        await renderLevel(n, palette);
      });
    }

    test('every device paints in $name, on, off and wrong', () {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      for (final d in DeviceModel.values) {
        for (final lit in [0.0, 0.5, 1.0]) {
          SigDeviceArt.draw(
            canvas,
            const Offset(40, 40),
            48,
            SigDeviceState(
              device: d,
              channel: 1,
              lit: lit,
              time: 0.3,
              wrong: lit == 0.5,
              celebrate: lit == 1,
            ),
            palette,
          );
        }
      }
      recorder.endRecording().dispose();
    });
  }
}
