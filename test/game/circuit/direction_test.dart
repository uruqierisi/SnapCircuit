import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/direction.dart';

void main() {
  group('Direction', () {
    test('uses the N=1 E=2 S=4 W=8 bitmask', () {
      expect([for (final d in Direction.values) d.bit], [1, 2, 4, 8]);
    });

    test('opposite pairs north/south and east/west', () {
      expect(Direction.north.opposite, Direction.south);
      expect(Direction.east.opposite, Direction.west);
      expect(Direction.south.opposite, Direction.north);
      expect(Direction.west.opposite, Direction.east);
    });

    test('rotates clockwise, including multiple and negative turns', () {
      expect(Direction.north.rotatedClockwise(), Direction.east);
      expect(Direction.west.rotatedClockwise(), Direction.north);
      expect(Direction.north.rotatedClockwise(2), Direction.south);
      expect(Direction.north.rotatedClockwise(-1), Direction.west);
    });

    test('deltas point at the neighbouring cell', () {
      expect((Direction.north.rowDelta, Direction.north.colDelta), (-1, 0));
      expect((Direction.east.rowDelta, Direction.east.colDelta), (0, 1));
      expect((Direction.south.rowDelta, Direction.south.colDelta), (1, 0));
      expect((Direction.west.rowDelta, Direction.west.colDelta), (0, -1));
    });

    test('codes round-trip and unknown codes are rejected', () {
      for (final d in Direction.values) {
        expect(Direction.fromCode(d.code), d);
      }
      expect(() => Direction.fromCode('X'), throwsFormatException);
    });
  });

  group('PortMask', () {
    test('rejects bits outside 0–15', () {
      expect(() => PortMask(-1), throwsRangeError);
      expect(() => PortMask(16), throwsRangeError);
      expect(PortMask(15), PortMask.all);
    });

    test('of() combines directions and has() reads them back', () {
      final mask = PortMask.of(const [Direction.north, Direction.west]);
      expect(mask.bits, 9);
      expect(mask.has(Direction.north), isTrue);
      expect(mask.has(Direction.east), isFalse);
      expect(mask.directions, [Direction.north, Direction.west]);
      expect(mask.count, 2);
    });

    test('rotates ports clockwise with wrap-around', () {
      final northEast = PortMask.of(const [Direction.north, Direction.east]);
      expect(
        northEast.rotatedClockwise(),
        PortMask.of(const [Direction.east, Direction.south]),
      );
      expect(
        PortMask.of(const [Direction.west]).rotatedClockwise(),
        PortMask.of(const [Direction.north]),
      );
      expect(northEast.rotatedClockwise(0), northEast);
      expect(northEast.rotatedClockwise(-1), northEast.rotatedClockwise(3));
    });

    test(
      'property: for every mask, 4 turns are identity and count is kept',
      () {
        for (var bits = 0; bits <= PortMask.fullBits; bits++) {
          final mask = PortMask(bits);
          expect(mask.rotatedClockwise(4), mask, reason: 'bits=$bits');
          var turned = mask;
          for (var i = 0; i < 4; i++) {
            turned = turned.rotatedClockwise();
            expect(turned.bits, inInclusiveRange(0, 15));
            expect(turned.count, mask.count, reason: 'bits=$bits turn=$i');
          }
          expect(turned, mask);
        }
      },
    );

    test('rotating a mask matches rotating each direction', () {
      for (var bits = 0; bits <= PortMask.fullBits; bits++) {
        final mask = PortMask(bits);
        expect(
          mask.rotatedClockwise(),
          PortMask.of(mask.directions.map((d) => d.rotatedClockwise())),
        );
      }
    });
  });
}
