import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';

void main() {
  group('MagneticSnapCurve', () {
    const curve = MagneticSnapCurve();

    test('starts at 0 and lands exactly on the quarter turn', () {
      expect(curve.transform(0), 0);
      expect(curve.transform(1), 1);
    });

    test('overshoots by at most 3 % (no bounce) and never goes back', () {
      var peak = 0.0;
      var prev = 0.0;
      var crossings = 0;
      for (var i = 1; i <= 1000; i++) {
        final v = curve.transform(i / 1000);
        if (v > peak) peak = v;
        if ((prev - 1) * (v - 1) < 0) crossings++;
        expect(v, greaterThanOrEqualTo(0));
        prev = v;
      }
      expect(peak, lessThanOrEqualTo(1.03 + 1e-9));
      expect(peak, greaterThan(1));
      expect(crossings, 1, reason: 'one overshoot, one settle: no wobble');
    });

    test('responds immediately: half the turn in the first quarter', () {
      expect(curve.transform(0.25), greaterThan(0.5));
    });

    test('is the tile rotation curve', () {
      expect(Motion.rotateCurve, isA<MagneticSnapCurve>());
    });
  });
}
