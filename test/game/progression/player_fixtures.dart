import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/levels/levels.dart';
import 'package:snap_circuit/game/state/game_session.dart';

import '../levels/level_fixtures.dart';

/// A three-level campaign built from handcrafted levels 1–3.
Campaign smallCampaign() => Campaign(
  id: 'test',
  version: 1,
  levels: [sampleLevel(1), sampleLevel(2), sampleLevel(3)],
);

GameSession accepted(SessionResult result) => switch (result) {
  SessionAccepted(:final session) => session,
  SessionRejected(:final reason) => throw StateError('rejected: $reason'),
};

/// Taps [session] along its level's stored witness until it is won.
GameSession playWitness(GameSession session, LevelDefinition level) {
  var s = session;
  for (final position in level.solution.board.positions) {
    final target = level.solution.board.tileAt(position).ports;
    while (s.puzzle.board.tileAt(position).ports != target) {
      s = accepted(s.rotate(position));
    }
  }
  return s;
}

/// Taps the first rotatable tile [count] times (wasting moves).
GameSession waste(GameSession session, int count) {
  var s = session;
  final cell = s.puzzle.board.positions.firstWhere(
    (p) => s.puzzle.board.tileAt(p).rotatesMeaningfully,
  );
  for (var i = 0; i < count; i++) {
    s = accepted(s.rotate(cell));
  }
  return s;
}

GridPosition firstRotatable(Board board) =>
    board.positions.firstWhere((p) => board.tileAt(p).rotatesMeaningfully);
