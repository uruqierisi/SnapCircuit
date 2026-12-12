import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/direction.dart';
import 'package:snap_circuit/game/circuit/tile.dart';

PortMask ports(List<Direction> directions) => PortMask.of(directions);

void main() {
  const n = Direction.north;
  const e = Direction.east;
  const s = Direction.south;
  const w = Direction.west;

  group('TileType', () {
    test('base ports at orientation 0', () {
      expect(TileType.straight.basePorts, ports([n, s]));
      expect(TileType.corner.basePorts, ports([n, e]));
      expect(TileType.tee.basePorts, ports([n, e, s]));
      expect(TileType.cross.basePorts, PortMask.all);
      expect(TileType.empty.basePorts, PortMask.none);
    });

    test('period equals the number of distinct orientations', () {
      for (final type in TileType.values) {
        final distinct = {
          for (var o = 0; o < 4; o++) type.basePorts.rotatedClockwise(o),
        };
        expect(distinct.length, type.period, reason: type.name);
      }
    });

    test('codes round-trip and unknown codes are rejected', () {
      for (final type in TileType.values) {
        expect(TileType.fromCode(type.code), type);
      }
      expect(() => TileType.fromCode('Q'), throwsFormatException);
    });
  });

  group('Tile', () {
    test('rejects orientations outside 0–3', () {
      expect(() => Tile(TileType.corner, orientation: 4), throwsRangeError);
      expect(() => Tile(TileType.corner, orientation: -1), throwsRangeError);
    });

    test('corner rotates through all four orientations clockwise', () {
      var tile = Tile(TileType.corner);
      final seen = <PortMask>[];
      for (var i = 0; i < 4; i++) {
        seen.add(tile.ports);
        tile = tile.rotatedClockwise();
      }
      expect(seen, [
        ports([n, e]),
        ports([e, s]),
        ports([s, w]),
        ports([w, n]),
      ]);
      expect(tile, Tile(TileType.corner));
    });

    test('straight tile repeats after two turns', () {
      final vertical = Tile(TileType.straight);
      expect(vertical.rotatedClockwise().ports, ports([e, w]));
      expect(
        vertical.rotatedClockwise().rotatedClockwise().ports,
        ports([n, s]),
      );
    });

    test('tee rotates its missing side clockwise', () {
      expect(Tile(TileType.tee, orientation: 1).ports, ports([e, s, w]));
      expect(Tile(TileType.tee, orientation: 3).ports, ports([w, n, e]));
    });

    test('cross and empty never rotate meaningfully', () {
      expect(Tile(TileType.cross).rotatesMeaningfully, isFalse);
      expect(Tile(TileType.cross).isRotatable, isTrue);
      expect(Tile.empty().isRotatable, isFalse);
      expect(Tile.empty().rotatesMeaningfully, isFalse);
    });

    test('locked tiles are not rotatable', () {
      final locked = Tile(TileType.corner, locked: true);
      expect(locked.isRotatable, isFalse);
      expect(locked.rotatesMeaningfully, isFalse);
      expect(Tile(TileType.corner).rotatesMeaningfully, isTrue);
    });

    test('turnsToReach counts clockwise taps or returns null', () {
      final corner = Tile(TileType.corner, orientation: 1); // E+S
      expect(corner.turnsToReach(ports([e, s])), 0);
      expect(corner.turnsToReach(ports([w, n])), 2);
      expect(corner.turnsToReach(ports([n, e])), 3);
      expect(corner.turnsToReach(ports([n, s])), isNull);
      final straight = Tile(TileType.straight, orientation: 1); // E+W
      expect(straight.turnsToReach(ports([n, s])), 1);
    });

    test('reachablePorts lists each distinct mask once in tap order', () {
      expect(Tile(TileType.straight, orientation: 1).reachablePorts, [
        ports([e, w]),
        ports([n, s]),
      ]);
      expect(Tile(TileType.cross).reachablePorts, [PortMask.all]);
      expect(Tile(TileType.corner).reachablePorts, hasLength(4));
    });

    test('token, equality and copyWith', () {
      final tile = Tile(TileType.tee, orientation: 2, locked: true);
      expect(tile.token, 'T2L');
      expect(Tile(TileType.straight, orientation: 1).token, 'S1');
      expect(tile, Tile(TileType.tee, orientation: 2, locked: true));
      expect(
        tile.hashCode,
        Tile(TileType.tee, orientation: 2, locked: true).hashCode,
      );
      expect(tile, isNot(Tile(TileType.tee, orientation: 2)));
      expect(tile.copyWith(locked: false).locked, isFalse);
      expect(tile.copyWith(orientation: 0).orientation, 0);
      expect(tile.toString(), 'Tile(T2L)');
    });
  });
}
