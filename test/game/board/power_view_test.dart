import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/board/channel_symbol.dart';
import 'package:snap_circuit/game/board/power_view.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

import 'board_fixtures.dart';

void main() {
  group('PowerView', () {
    test('links are reciprocal and only name the tile ports', () {
      for (final n in [1, 16, 50, 100]) {
        var s = sessionFor(n);
        for (final p in witnessTaps(s, n)) {
          s = rotated(s, p);
        }
        final board = s.puzzle.board;
        final view = PowerView.of(s.puzzle, s.analysis);
        for (final p in board.positions) {
          final links = view.links[p] ?? const {};
          for (final d in links) {
            expect(board.tileAt(p).ports.directions, contains(d));
            final q = p.step(d);
            if (board.contains(q)) {
              expect(view.links[q], contains(d.opposite), reason: '$n $p $d');
            }
          }
        }
        // Solved: every terminal's boundary tile links towards it.
        for (final a in [
          for (final x in s.puzzle.sources) x.anchor,
          for (final x in s.puzzle.receivers) x.anchor,
        ]) {
          expect(view.links[a.cell], contains(a.side), reason: '$n $a');
        }
      }
    });

    test('an unsolved start reports unpowered receivers', () {
      final s = sessionFor(1);
      final view = PowerView.of(s.puzzle, s.analysis);
      expect(view.solved, isFalse);
      expect(view.receivers, hasLength(s.puzzle.receivers.length));
      expect(view.at(const GridPosition(99, 99)), TilePower.off);
    });

    test('the stored solution powers every receiver along a flow', () {
      var s = sessionFor(20);
      for (final p in witnessTaps(s, 20)) {
        s = rotated(s, p);
      }
      final view = PowerView.of(s.puzzle, s.analysis);
      expect(view.solved, isTrue);
      expect(view.sources, isNotEmpty);
      final powered = view.tiles.values.where((t) => t.isPowered).toList();
      expect(powered, isNotEmpty);
      for (final t in powered) {
        expect(t.shorted, isFalse);
        expect(t.depth, isNotNull);
        // A powered conduit carries flow in or out of the tile.
        expect(t.outward.length + t.inward.length, greaterThan(0));
        expect(t.outward.intersection(t.inward), isEmpty);
      }
    });

    test('tile power compares by value', () {
      const a = TilePower(
        channel: 0,
        shorted: false,
        depth: 1,
        outward: {Direction.east},
        inward: {Direction.west},
      );
      const b = TilePower(
        channel: 0,
        shorted: false,
        depth: 1,
        outward: {Direction.east},
        inward: {Direction.west},
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(TilePower.off));
    });
  });

  group('ChannelSymbol', () {
    test('each channel has a distinct, wrapping symbol', () {
      final n = ChannelSymbol.values.length;
      final symbols = {for (var i = 0; i < n; i++) ChannelSymbol.forChannel(i)};
      expect(symbols, hasLength(n));
      expect(ChannelSymbol.forChannel(n), ChannelSymbol.forChannel(0));
    });

    test('every symbol is a compact shape around its centre', () {
      for (final s in ChannelSymbol.values) {
        final bounds = s.path(Offset.zero, 10).getBounds();
        expect(bounds.isEmpty, isFalse, reason: s.label);
        expect(bounds.width, lessThanOrEqualTo(23), reason: s.label);
        expect(bounds.height, lessThanOrEqualTo(23), reason: s.label);
      }
    });
  });
}
