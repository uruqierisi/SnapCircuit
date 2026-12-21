import 'dart:ui' show Offset;

import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/gameplay/sig_cue_sound.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_flow.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/feel/connection_tier.dart';
import 'package:snap_circuit/game/progression/player_boosters.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

/// Touch on the board: the press, the turn and a refused tap. Every
/// accepted tap is one engine move, processed exactly once.
mixin SigGameplayInput on SigGameplayFlow {
  /// Touch-down: the tile under the finger sinks at once.
  void pressAt(Offset point) {
    final g = game;
    if (g == null || stage != PlayStage.play || paused) return;
    final p = g.tileAt(point);
    if (p == null) return;
    g.press(p);
    feedback.play(SigSound.tap);
  }

  void releasePress() => game?.release();

  void tapAt(Offset point) {
    final g = game;
    if (g == null || stage != PlayStage.play || paused) return;
    final p = g.tileAt(point);
    if (p == null || interceptTap(p)) return;
    turning = p;
    final before = ref.read(playerControllerProvider).value?.player.active;
    final result = controller.act(
      (player, campaign, config, now) =>
          player.rotateTile(p, campaign, config, nowMs: now),
    );
    turning = null;
    switch (result) {
      case PlayerUpdated(:final state):
        _noteSurge(before, state.active);
        feedback.play(SigSound.rotate);
        later(SigMotion.rotate * 0.8, () => feedback.play(SigSound.snap));
        if (lowMovesCue(state.active) case final cue?) {
          later(SigMotion.rotate, () => feedback.play(cue));
        }
      case PlayerRejected(:final reason):
        g
          ..release()
          ..refuse(p);
        feedback.play(SigSound.invalid);
        onTapRefused(reason);
      case null:
        g.release();
    }
  }

  /// Remembers a POWER SURGE (three or more devices switched on by one
  /// move) from the engine's analysis, for the victory moments.
  void _noteSurge(GameSession? before, GameSession? after) {
    if (attemptSurge || before == null || after == null) return;
    final change = ConnectionChange.between(
      CircuitAnalyzer.analyze(before.puzzle),
      CircuitAnalyzer.analyze(after.puzzle),
      after.puzzle,
    );
    if (change.isSurge) attemptSurge = true;
  }
}
