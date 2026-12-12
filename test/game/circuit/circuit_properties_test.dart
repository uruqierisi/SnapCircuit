import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Seeded randomized checks of engine invariants (TEST_STRATEGY §3).
/// Every failure reports its seed so it can be reproduced exactly.
void main() {
  const seeds = 300;

  CircuitPuzzle randomPuzzle(Random random) {
    final rows = 1 + random.nextInt(7);
    final cols = 1 + random.nextInt(7);
    final board = Board(
      rows: rows,
      cols: cols,
      tiles: List.generate(
        rows * cols,
        (_) => Tile(
          TileType.values[random.nextInt(TileType.values.length)],
          orientation: random.nextInt(4),
          locked: random.nextInt(6) == 0,
        ),
      ),
    );
    final anchors = [
      for (final position in board.positions)
        for (final side in Direction.values)
          if (board.isBoundary(position, side)) TerminalAnchor(position, side),
    ]..shuffle(random);
    final channelCount = 1 + random.nextInt(3);
    final sourceCount = 1 + random.nextInt(min(3, anchors.length - 1));
    final sources = [
      for (var i = 0; i < sourceCount; i++)
        PowerSource(
          id: 's$i',
          anchor: anchors[i],
          channel: ChannelId(i % channelCount),
        ),
    ];
    final usedChannels = sources.map((s) => s.channel).toList();
    final receiverCount = 1 + random.nextInt(anchors.length - sourceCount);
    final receivers = [
      for (var i = 0; i < min(receiverCount, 6); i++)
        Receiver(
          id: 'r$i',
          kind: DeviceKind.values[i % DeviceKind.values.length],
          anchor: anchors[sourceCount + i],
          channel: usedChannels[random.nextInt(usedChannels.length)],
          required: i == 0 || random.nextBool(),
        ),
    ];
    return CircuitPuzzle(board: board, sources: sources, receivers: receivers);
  }

  void forEachSeed(void Function(int seed, CircuitPuzzle puzzle) check) {
    for (var seed = 0; seed < seeds; seed++) {
      check(seed, randomPuzzle(Random(seed)));
    }
  }

  test('connections are reciprocal and linked cells share a component', () {
    forEachSeed((seed, puzzle) {
      final board = puzzle.board;
      final analysis = CircuitAnalyzer.analyze(puzzle);
      for (final position in board.positions) {
        for (final d in Direction.values) {
          final linked = board.connects(position, d);
          final neighbour = position.step(d);
          if (board.contains(neighbour)) {
            expect(
              board.connects(neighbour, d.opposite),
              linked,
              reason: 'seed $seed $position $d',
            );
          }
          if (linked) {
            expect(
              analysis.componentAt(neighbour),
              analysis.componentAt(position),
              reason: 'seed $seed $position $d',
            );
          }
        }
      }
    });
  });

  test(
    'powered cells have a flow depth and neighbours differ by at most 1',
    () {
      forEachSeed((seed, puzzle) {
        final board = puzzle.board;
        final analysis = CircuitAnalyzer.analyze(puzzle);
        for (final position in board.positions) {
          final depth = analysis.flowDepthAt(position);
          expect(
            depth != null,
            analysis.isPowered(position),
            reason: 'seed $seed $position',
          );
          if (depth == null) continue;
          for (final d in Direction.values) {
            if (!board.connects(position, d)) continue;
            final other = analysis.flowDepthAt(position.step(d));
            expect(other, isNotNull, reason: 'seed $seed');
            expect((other! - depth).abs(), lessThanOrEqualTo(1));
          }
        }
      });
    },
  );

  test('analysis is deterministic and independent of terminal order', () {
    forEachSeed((seed, puzzle) {
      final first = CircuitAnalyzer.analyze(puzzle);
      final reordered = CircuitAnalyzer.analyze(
        CircuitPuzzle(
          board: puzzle.board,
          sources: puzzle.sources.reversed.toList(),
          receivers: puzzle.receivers.reversed.toList(),
        ),
      );
      for (final id in first.receiverStates.keys) {
        expect(
          reordered.receiverState(id),
          first.receiverState(id),
          reason: 'seed $seed $id',
        );
      }
      for (final position in puzzle.board.positions) {
        expect(
          reordered.channelsAt(position),
          first.channelsAt(position),
          reason: 'seed $seed $position',
        );
        expect(reordered.flowDepthAt(position), first.flowDepthAt(position));
        expect(reordered.componentAt(position), first.componentAt(position));
      }
      expect(reordered.isSolved, first.isSolved, reason: 'seed $seed');
    });
  });

  test('isSolved means exactly: every required receiver is powered', () {
    forEachSeed((seed, puzzle) {
      final analysis = CircuitAnalyzer.analyze(puzzle);
      final expected = puzzle.receivers
          .where((r) => r.required)
          .every((r) => analysis.receiverState(r.id) == ReceiverState.powered);
      expect(analysis.isSolved, expected, reason: 'seed $seed');
    });
  });

  test('a powered receiver sees exactly its own channel', () {
    forEachSeed((seed, puzzle) {
      final analysis = CircuitAnalyzer.analyze(puzzle);
      for (final r in puzzle.receivers) {
        if (analysis.receiverState(r.id) != ReceiverState.powered) continue;
        expect(analysis.channelsAt(r.anchor.cell), {
          r.channel,
        }, reason: 'seed $seed ${r.id}');
        expect(
          puzzle.board.tileAt(r.anchor.cell).ports.has(r.anchor.side),
          isTrue,
        );
      }
    });
  });

  test('four rotations restore every tile; locked tiles never change', () {
    forEachSeed((seed, puzzle) {
      final original = puzzle.board;
      for (final position in original.positions) {
        var board = original;
        for (var i = 0; i < 4; i++) {
          final outcome = board.rotate(position);
          switch (outcome) {
            case Rotated(board: final next):
              expect(original.tileAt(position).rotatesMeaningfully, isTrue);
              expect(
                next.tileAt(position).ports.count,
                original.tileAt(position).ports.count,
              );
              board = next;
            case RotationBlockedLocked():
              expect(
                original.tileAt(position).locked,
                isTrue,
                reason: 'seed $seed',
              );
            case RotationWithoutEffect():
              expect(original.tileAt(position).rotatesMeaningfully, isFalse);
          }
        }
        expect(board, original, reason: 'seed $seed $position');
      }
    });
  });
}
