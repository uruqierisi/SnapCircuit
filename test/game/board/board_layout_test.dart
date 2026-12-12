import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/game/board/board_layout.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

import '../../helpers/pump_app.dart';

void main() {
  // A typical phone game area (logical pixels) below the HUD.
  const width = 412.0;
  const height = 560.0;

  Set<Direction> sidesOf(int number) {
    final puzzle = bundledCampaign().byNumber(number)!.puzzle;
    return {
      for (final s in puzzle.sources) s.anchor.side,
      for (final r in puzzle.receivers) r.anchor.side,
    };
  }

  group('BoardLayout.fit', () {
    test('a board without side terminals uses 90 % of the width', () {
      final l = BoardLayout.fit(width: width, height: height, rows: 5, cols: 5);
      expect(
        l.frame.width,
        closeTo(width * LayoutTokens.boardWidthFraction, 0.01),
      );
      expect(l.frame.center.dx, closeTo(width / 2, 0.01));
    });

    for (final n in [3, 4, 5, 6, 7]) {
      test('$n×$n tiles are square and fit with terminals on all sides', () {
        final l = BoardLayout.fit(
          width: width,
          height: height,
          rows: n,
          cols: n,
          terminalSides: Direction.values.toSet(),
        );
        final first = l.tileRect(const GridPosition(0, 0));
        expect(first.width, closeTo(first.height, 1e-9));
        expect(l.frame.width, greaterThan(width * 0.6));
        for (final side in Direction.values) {
          final edge = switch (side) {
            Direction.north || Direction.south => GridPosition(
              side == Direction.north ? 0 : n - 1,
              n ~/ 2,
            ),
            _ => GridPosition(n ~/ 2, side == Direction.west ? 0 : n - 1),
          };
          final c = l.terminalCenter(TerminalAnchor(edge, side));
          final half = l.terminalSize / 2;
          expect(c.dx - half, greaterThanOrEqualTo(-0.01), reason: '$side');
          expect(c.dx + half, lessThanOrEqualTo(width + 0.01), reason: '$side');
          expect(c.dy - half, greaterThanOrEqualTo(-0.01), reason: '$side');
          expect(
            c.dy + half,
            lessThanOrEqualTo(height + 0.01),
            reason: '$side',
          );
        }
      });
    }

    test('terminal size is clamped', () {
      expect(BoardLayout.terminalSizeFor(10), BoardLayout.minTerminal);
      expect(BoardLayout.terminalSizeFor(500), BoardLayout.maxTerminal);
    });

    test('a short area shrinks the board to fit the height', () {
      final l = BoardLayout.fit(width: width, height: 240, rows: 7, cols: 7);
      expect(l.frame.height, lessThanOrEqualTo(240));
    });

    test('a zero area gives an empty layout instead of throwing', () {
      final l = BoardLayout.fit(width: 0, height: 0, rows: 3, cols: 3);
      expect(l.tileSize, 0);
      expect(l.frame, Rect.zero);
    });

    test('an empty board is a programming error', () {
      expect(
        () => BoardLayout.fit(width: 1, height: 1, rows: 0, cols: 3),
        throwsArgumentError,
      );
    });

    test('hit testing maps points to tiles and misses outside', () {
      final l = BoardLayout.fit(width: width, height: height, rows: 4, cols: 4);
      for (final p in [const GridPosition(0, 0), const GridPosition(3, 2)]) {
        expect(l.hitTest(l.tileRect(p).center), p);
      }
      expect(l.hitTest(const Offset(-5, -5)), isNull);
    });

    test('every campaign level fits in a phone game area', () {
      for (final level in bundledCampaign().levels) {
        final b = level.puzzle.board;
        final l = BoardLayout.fit(
          width: width,
          height: height,
          rows: b.rows,
          cols: b.cols,
          terminalSides: sidesOf(level.number),
        );
        expect(l.tileSize, greaterThan(40), reason: level.id);
      }
    });
  });
}
