import 'package:snap_circuit/game/levels/level_codec.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/game/state/history_entry.dart';
import 'package:snap_circuit/game/state/session_phase.dart';

/// JSON of the active attempt inside the save document (TDD §7).
Map<String, Object?> encodeSession(GameSession s) => {
  'levelId': s.levelId,
  'attemptId': s.attemptId,
  'tiles': LevelCodec.boardToRows(s.puzzle.board),
  'moveBudget': s.moveBudget,
  'movesUsed': s.movesUsed,
  'phase': s.phase.code,
  'wonStars': switch (s.phase) {
    Won(:final stars) => stars,
    _ => null,
  },
  'meaningfulAction': s.meaningfulAction,
  'freeTurnArmed': s.freeTurnArmed,
  'undosUsed': s.undosUsed,
  'shufflesUsed': s.shufflesUsed,
  'boostersUsed': s.boostersUsed,
  'history': [
    for (final entry in s.history)
      switch (entry) {
        ManualRotation(:final position, :final previous, :final charged) => {
          'type': 'rotation',
          'row': position.row,
          'col': position.col,
          'previous': previous.token,
          'charged': charged,
        },
        HistoryBarrier() => {'type': 'barrier'},
      },
  ],
};
