import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/services/audio/music_scene.dart';

void main() {
  double g(MusicScene s, MusicLayer l) => s.gainOf(l);

  test('Home is the base with the warm melody, nothing else', () {
    expect(g(MusicScene.menu, MusicLayer.base), 1);
    expect(g(MusicScene.menu, MusicLayer.home), greaterThan(0));
    expect(g(MusicScene.menu, MusicLayer.tension), 0);
    expect(g(MusicScene.menu, MusicLayer.pulse), 0);
    // Even if a play flag leaks through, Home stays welcoming.
    const odd = MusicScene(home: true, difficult: true, lowMoves: true);
    expect(g(odd, MusicLayer.tension), 0);
    expect(g(odd, MusicLayer.pulse), 0);
  });

  test('play adds tension for hard puzzles and a pulse for low moves', () {
    expect(g(MusicScene.play, MusicLayer.home), 0);
    expect(g(MusicScene.play, MusicLayer.tension), 0);
    final hard = MusicScene.play.copyWith(difficult: true);
    expect(g(hard, MusicLayer.tension), greaterThan(0));
    final late = hard.copyWith(lowMoves: true);
    expect(g(late, MusicLayer.pulse), greaterThan(0));
    expect(g(late, MusicLayer.tension), greaterThan(0));
  });

  test('a sting ducks every layer, never silences the base', () {
    final d = MusicScene.play.copyWith(ducked: true);
    expect(g(d, MusicLayer.base), MusicScene.duckGain);
  });

  test('volume changes ramp smoothly, never jump', () {
    var v = 0.0;
    var steps = 0;
    while (v < 1) {
      final next = MusicRamp.step(v, 1, 0.05);
      expect(next - v, lessThanOrEqualTo(0.05 / MusicRamp.fade + 1e-9));
      v = next;
      steps++;
    }
    expect(steps * 0.05, closeTo(MusicRamp.fade, 0.06));
    expect(MusicRamp.step(0.5, 0.5, 0.05), 0.5);
    expect(MusicRamp.step(0.3, 0.0, 0.05), lessThan(0.3));
  });

  test('every layer is its own loop file', () {
    expect(MusicLayer.values.map((l) => l.file).toSet(), hasLength(4));
  });
}
