import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/board/sig_feel.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Phase 17.3 tactile feedback: bounded, deterministic, cheap.
void main() {
  const r = Rect.fromLTWH(0, 0, 80, 80);

  test('a turning tile lifts most at mid-turn and rests at both ends', () {
    expect(SigFeel.liftAt(r, 0), closeTo(0, 1e-9));
    expect(SigFeel.liftAt(r, 1), closeTo(0, 1e-9));
    expect(SigFeel.liftAt(r, 0.5), closeTo(-80 * SigFeel.lift * 0.5, 1e-9));
  });

  test('every effect draws without error over its whole life', () {
    final rec = PictureRecorder();
    final c = Canvas(rec);
    const pos = GridPosition(2, 3);
    for (var i = 0; i <= 20; i++) {
      final k = i / 20;
      SigFeel.shadow(c, r, 10, k, const Color(0xFF000000));
      SigFeel.snap(c, r, 10, k, const Color(0xFFFFFFFF));
      SigFeel.crackle(
        c,
        r,
        pos,
        k * 10,
        const Color(0xFF00FF00),
        const Color(0xFFFFFFFF),
      );
    }
    rec.endRecording().dispose();
  });

  test('crackles are rare, deterministic and differ between tiles', () {
    var a = 0;
    var b = 0;
    var same = 0;
    const frames = 3600;
    for (var f = 0; f < frames; f++) {
      final t = f / 60;
      final x = SigFeel.crackleAt(const GridPosition(1, 1), t);
      final y = SigFeel.crackleAt(const GridPosition(0, 2), t);
      expect(SigFeel.crackleAt(const GridPosition(1, 1), t), x);
      if (x != null) a++;
      if (y != null) b++;
      if (x != null && y != null) same++;
    }
    expect(a, greaterThan(0));
    expect(a, lessThan(frames ~/ 10));
    expect(b, greaterThan(0));
    expect(same, lessThan(a));
  });
}
