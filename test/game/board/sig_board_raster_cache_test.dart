import 'dart:io';
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/board/board_scene.dart';
import 'package:snap_circuit/game/board/sig_board_game.dart';
import 'package:snap_circuit/game/board/sig_raster_cache.dart';

import 'board_fixtures.dart';

const _w = 412;
const _h = 560;
const _ratio = 2.0;

/// RGBA pixels of one frame of [game], drawn as on a 2x screen.
Future<Uint8List> _pixels(SigBoardGame game) async {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)..scale(_ratio);
  game.render(canvas);
  final picture = recorder.endRecording();
  final image = await picture.toImage(
    (_w * _ratio).round(),
    (_h * _ratio).round(),
  );
  final data = await image.toByteData();
  picture.dispose();
  image.dispose();
  return data!.buffer.asUint8List();
}

/// Largest channel difference and the share of pixels differing by more
/// than 8 of 255.
(int, double) _diff(Uint8List a, Uint8List b) {
  var worst = 0;
  var off = 0;
  for (var i = 0; i < a.length; i += 4) {
    var px = 0;
    for (var c = 0; c < 4; c++) {
      final d = (a[i + c] - b[i + c]).abs();
      if (d > px) px = d;
    }
    if (px > worst) worst = px;
    if (px > 8) off++;
  }
  return (worst, off / (a.length / 4));
}

/// Phase 18D Part 2: the static board drawn from its cached rasters looks
/// the same as the board drawn tile by tile.
void main() {
  Future<SigBoardGame> settled(int number, SignaturePalette palette) async {
    var session = sessionFor(number);
    final game = SigBoardGame(
      scene: PuzzleScene(session.puzzle),
      palette: palette,
      pixelRatio: _ratio,
    );
    final loaded = await initializeGame(() => game);
    loaded.onGameResize(Vector2(_w.toDouble(), _h.toDouble()));
    for (final p in witnessTaps(session, number)) {
      session = rotated(session, p);
      loaded.show(PuzzleScene(session.puzzle), turned: p);
      loaded.update(1 / 60);
    }
    // Let every turn land and the power ramp settle (no celebration).
    for (var i = 0; i < 120; i++) {
      loaded.update(1 / 30);
    }
    return loaded;
  }

  for (final palette in [SignaturePalette.light, SignaturePalette.darkMode]) {
    final name = palette.dark ? 'dark' : 'light';
    for (final n in [10, 36, 88]) {
      test('solved level $n in $name matches direct drawing', () async {
        final game = await settled(n, palette);
        game.rasterCache = false;
        final direct = await _pixels(game);
        game.rasterCache = true;
        final cached = await _pixels(game);
        expect(game.tilesFromRaster, isTrue, reason: 'static path taken');
        final (worst, share) = _diff(direct, cached);
        debugPrint('RASTER level $n $name worst=$worst share=$share');
        // Resampling the tile rasters a second time may move an edge
        // pixel slightly; nothing else may change.
        expect(share, lessThan(0.002), reason: 'worst channel diff $worst');
        expect(worst, lessThanOrEqualTo(6));
      });
    }
  }

  // While a tile turns and the power changes, only the changing tiles
  // are drawn on top of the cached rest; they may overlap a neighbour's
  // edge in the other order, nothing more.
  for (final n in [10, 36]) {
    test('level $n mid-move matches direct drawing', () async {
      var session = sessionFor(n);
      final game = SigBoardGame(
        scene: PuzzleScene(session.puzzle),
        palette: SignaturePalette.darkMode,
        pixelRatio: _ratio,
      );
      final loaded = await initializeGame(() => game);
      loaded.onGameResize(Vector2(_w.toDouble(), _h.toDouble()));
      final taps = witnessTaps(session, n);
      for (final p in taps.take(taps.length - 1)) {
        session = rotated(session, p);
        loaded.show(PuzzleScene(session.puzzle), turned: p);
        loaded.update(1 / 60);
      }
      for (var i = 0; i < 120; i++) {
        loaded.update(1 / 30);
      }
      session = rotated(session, taps.last);
      loaded.show(PuzzleScene(session.puzzle), turned: taps.last);
      for (final step in [0.05, 0.05, 0.1]) {
        loaded.update(step);
        loaded.rasterCache = false;
        final direct = await _pixels(loaded);
        loaded.rasterCache = true;
        final cached = await _pixels(loaded);
        expect(loaded.tilesFromRaster, isTrue);
        final (worst, share) = _diff(direct, cached);
        debugPrint('RASTER mid-move level $n worst=$worst share=$share');
        const out = String.fromEnvironment('RASTER_OUT');
        if (out.isNotEmpty) {
          for (final (name, px) in [('direct', direct), ('cached', cached)]) {
            File('$out/mid_${n}_${step}_$name.rgba').writeAsBytesSync(px);
          }
        }
        expect(share, lessThan(0.01));
      }
    });
  }

  test('the cache re-renders only when its key or bounds change', () {
    final cache = SigRasterCache(pixelRatio: 2);
    var renders = 0;
    void draw(Object key, Rect bounds) {
      final recorder = PictureRecorder();
      cache.draw(Canvas(recorder), bounds, key, (c) {
        renders++;
        c.drawRect(bounds, Paint());
      });
      recorder.endRecording().dispose();
    }

    const a = Rect.fromLTWH(10.3, 20.7, 100, 80);
    draw('k', a);
    draw('k', a);
    expect(renders, 1);
    draw('k2', a);
    expect(renders, 2);
    draw('k2', a.shift(const Offset(4, 0)));
    expect(renders, 3);
    expect(cache.holdsImage, isTrue);
    cache.dispose();
    expect(cache.holdsImage, isFalse);
  });
}
