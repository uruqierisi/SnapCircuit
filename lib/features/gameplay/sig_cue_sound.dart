import 'package:snap_circuit/game/board/sig_energy.dart';
import 'package:snap_circuit/game/energy/energy_kind.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

/// The sound of each board cue (gameplay and the design lab share it).
/// A connection speaks in its energy identity's voice when [kind] is
/// known (Phase 18E).
SigSound soundOfCue(SigCue cue, {EnergyKind? kind}) => switch (cue) {
  SigCue.connect => kind == null ? SigSound.connect : connectSoundOf(kind),
  SigCue.junction => SigSound.junction,
  SigCue.deviceOn => SigSound.deviceOn,
  SigCue.deviceChain => SigSound.deviceChain,
  SigCue.deviceChainHigh => SigSound.deviceChainHigh,
  SigCue.disconnect => SigSound.disconnect,
  SigCue.wrong => SigSound.wrong,
  SigCue.connectLong => SigSound.connectLong,
  SigCue.surge => SigSound.powerSurge,
  SigCue.complete => SigSound.circuitComplete,
};

/// The connection sound of energy identity [kind] (Phase 18E): Blue
/// crisp, Orange warm, Green smooth, Purple resonant, Red deeper, Cyan
/// shimmering, Gold a harmonic chime, Pink a sweep.
SigSound connectSoundOf(EnergyKind kind) => switch (kind) {
  EnergyKind.electricBlue => SigSound.connectBlue,
  EnergyKind.solarOrange => SigSound.connectOrange,
  EnergyKind.plasmaGreen => SigSound.connectGreen,
  EnergyKind.quantumPurple => SigSound.connectPurple,
  EnergyKind.reactorRed => SigSound.connectRed,
  EnergyKind.cryoCyan => SigSound.connectCyan,
  EnergyKind.goldenEnergy => SigSound.connectGold,
  EnergyKind.fusionPink => SigSound.connectPink,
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
