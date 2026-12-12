import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/game/board/board_layout.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

import '../../helpers/pump_app.dart';

/// Game areas (logical px) left for the board on representative phones,
/// from a small 320-wide phone to a 560-wide constrained foldable.
/// The last value is the smallest tile allowed there: 7×7 on a 320-wide
/// phone and 360-wide phones are the only cases below 38 px (DESIGN_SYSTEM §5 limitation).
const _viewports = <(String, double, double, double)>[
  ('small 320×420', 320, 420, 32),
  ('compact 360×470', 360, 470, 36),
  ('standard 393×540', 393, 540, 38),
  ('pixel 412×600', 412, 600, 38),
  ('tall 430×690', 430, 690, 38),
  ('foldable 560×640', 560, 640, 38),
];

void main() {
  List<TerminalAnchor> anchorsOf(CircuitPuzzle p) => [
    for (final s in p.sources) s.anchor,
    for (final r in p.receivers) r.anchor,
  ];

  BoardLayout layoutFor(CircuitPuzzle p, double w, double h) => BoardLayout.fit(
    width: w,
    height: h,
    rows: p.board.rows,
    cols: p.board.cols,
    terminalSides: {for (final a in anchorsOf(p)) a.side},
  );

  group('clipping regression (every level × every viewport)', () {
    for (final (name, w, h, minTile) in _viewports) {
      test('nothing is clipped on $name', () {
        final area = Rect.fromLTWH(0, 0, w, h);
        for (final level in bundledCampaign().levels) {
          final p = level.puzzle;
          final l = layoutFor(p, w, h);
          final bounds = l.assemblyBounds(anchorsOf(p));
          expect(
            area.inflate(0.01).contains(bounds.topLeft) &&
                area.inflate(0.01).contains(bounds.bottomRight),
            isTrue,
            reason: '${level.id}: $bounds outside $area',
          );
          // Terminal art never overlaps (glow margins may blend).
          final rects = [
            for (final a in anchorsOf(p))
              Rect.fromCircle(
                center: l.terminalCenter(a),
                radius: l.terminalSize / 2,
              ),
          ];
          for (var i = 0; i < rects.length; i++) {
            for (var j = i + 1; j < rects.length; j++) {
              final o = rects[i].intersect(rects[j]);
              expect(
                o.width <= 0.5 || o.height <= 0.5,
                isTrue,
                reason: '${level.id}: terminals $i and $j overlap',
              );
            }
          }
          // Tiles stay comfortable to tap.
          expect(l.tileSize, greaterThanOrEqualTo(minTile), reason: level.id);
        }
      });
    }

    test('level 16 (left-side source and device) is centred as a whole', () {
      final p = bundledCampaign().byNumber(16)!.puzzle;
      final l = layoutFor(p, 412, 600);
      final b = l.assemblyBounds(anchorsOf(p));
      expect(b.left, greaterThanOrEqualTo(0));
      expect(b.left, closeTo(412 - b.right, 0.5));
    });
  });

  group('BoardLayout.fit', () {
    test('a board without terminals meets the 90 % width target', () {
      final l = BoardLayout.fit(width: 412, height: 600, rows: 5, cols: 5);
      expect(
        l.frame.width,
        closeTo(412 * LayoutTokens.boardWidthFraction, 0.01),
      );
      expect(l.frame.center.dx, closeTo(206, 0.01));
    });

    test('the assembly uses most of the width', () {
      for (final level in bundledCampaign().levels) {
        final p = level.puzzle;
        final l = layoutFor(p, 412, 600);
        final b = l.assemblyBounds(anchorsOf(p));
        expect(b.width, greaterThan(412 * 0.8), reason: level.id);
      }
    });

    test('the board is anchored to the top of the area', () {
      final p = bundledCampaign().byNumber(1)!.puzzle;
      final l = layoutFor(p, 412, 900);
      expect(l.assemblyBounds(anchorsOf(p)).top, closeTo(0, 0.01));
    });

    test('tiles are square; terminal size is clamped', () {
      final l = BoardLayout.fit(width: 412, height: 600, rows: 4, cols: 4);
      final r = l.tileRect(const GridPosition(1, 2));
      expect(r.width, closeTo(r.height, 1e-9));
      expect(BoardLayout.terminalSizeFor(40), BoardLayout.minTerminal);
      expect(BoardLayout.terminalSizeFor(20), lessThan(20 * 1.04));
      expect(BoardLayout.terminalSizeFor(500), BoardLayout.maxTerminal);
    });

    test('a short area shrinks the board to fit the height', () {
      final l = BoardLayout.fit(width: 412, height: 240, rows: 7, cols: 7);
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
      final l = BoardLayout.fit(width: 412, height: 600, rows: 4, cols: 4);
      for (final p in [const GridPosition(0, 0), const GridPosition(3, 2)]) {
        expect(l.hitTest(l.tileRect(p).center), p);
      }
      expect(l.hitTest(const Offset(-5, -5)), isNull);
    });
  });

  // Phase 5 checks, kept verbatim (412 × 560 game area).
  group('Phase 5 layout guarantees', () {
    const width = 412.0;
    const height = 560.0;

    Set<Direction> sidesOf(int number) {
      final puzzle = bundledCampaign().byNumber(number)!.puzzle;
      return {
        for (final s in puzzle.sources) s.anchor.side,
        for (final r in puzzle.receivers) r.anchor.side,
      };
    }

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
          // Stricter than Phase 5: the full visual rect, not the art box.
          final r = l.terminalVisualRect(TerminalAnchor(edge, side));
          expect(r.left, greaterThanOrEqualTo(-0.01), reason: '$side');
          expect(r.right, lessThanOrEqualTo(width + 0.01), reason: '$side');
          expect(r.top, greaterThanOrEqualTo(-0.01), reason: '$side');
          expect(r.bottom, lessThanOrEqualTo(height + 0.01), reason: '$side');
        }
      });
    }

    test('terminal size is clamped (and never wider than the pitch)', () {
      // Phase 5 asserted terminalSizeFor(10) == minTerminal. Phase 5.1 caps
      // terminals at 92 % of the tile pitch so neighbours never overlap
      // (D-049), so a 10 px tile now gets a smaller terminal than the
      // minimum: asserted exactly here.
      expect(BoardLayout.terminalSizeFor(10), closeTo(10 * 1.04 * 0.92, 1e-9));
      expect(BoardLayout.terminalSizeFor(40), BoardLayout.minTerminal);
      expect(BoardLayout.terminalSizeFor(500), BoardLayout.maxTerminal);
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
