import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/levels/level_definition.dart';
import 'package:snap_circuit/game/state/game_session.dart';

import '../../helpers/pump_app.dart';

/// Campaign level [number].
LevelDefinition level(int number) => bundledCampaign().byNumber(number)!;

/// A fresh attempt at campaign level [number].
GameSession sessionFor(int number, {String attemptId = 'a1'}) {
  final l = level(number);
  return GameSession.start(
    levelId: l.id,
    attemptId: attemptId,
    puzzle: l.puzzle,
    moveBudget: l.moveBudget,
    stars: l.stars,
  );
}

/// The taps that turn [session]'s board into the level's stored solution.
List<GridPosition> witnessTaps(GameSession session, int number) {
  final l = level(number);
  final taps = <GridPosition>[];
  for (final p in session.puzzle.board.positions) {
    final n = session.puzzle.board
        .tileAt(p)
        .turnsToReach(l.solution.board.tileAt(p).ports);
    if (n == null) throw StateError('witness unreachable at $p');
    taps.addAll(List.filled(n, p));
  }
  return taps;
}

/// Applies [cell]'s rotation, failing loudly when it is rejected.
GameSession rotated(GameSession s, GridPosition cell) =>
    switch (s.rotate(cell)) {
      SessionAccepted(:final session) => session,
      SessionRejected(:final reason) => throw StateError('rejected: $reason'),
    };
