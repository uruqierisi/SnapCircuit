import 'package:snap_circuit/game/board/sig_energy.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

/// The sound of each board cue (gameplay and the design lab share it).
SigSound soundOfCue(SigCue cue) => switch (cue) {
  SigCue.connect => SigSound.connect,
  SigCue.junction => SigSound.junction,
  SigCue.deviceOn => SigSound.deviceOn,
  SigCue.deviceChain => SigSound.deviceChain,
  SigCue.deviceChainHigh => SigSound.deviceChainHigh,
  SigCue.disconnect => SigSound.disconnect,
  SigCue.wrong => SigSound.wrong,
};

/// The countdown cue after a move (Phase 18D): a soft tick with three or
/// two moves left, a firmer one on the last move; nothing otherwise, nor
/// once the attempt has ended (a win or Out of Moves speaks for itself).
SigSound? lowMovesCue(GameSession? session) {
  if (session == null || session.phase.isTerminal) return null;
  return switch (session.movesLeft) {
    1 => SigSound.movesLast,
    2 || 3 => SigSound.movesLow,
    _ => null,
  };
}
