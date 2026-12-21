import 'package:flutter/widgets.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_flow.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_results.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/services/audio/music_scene.dart';
import 'package:snap_circuit/shared/audio/music_scope.dart';

/// The adaptive music during play (Phase 18F §14.2): calm by default, a
/// tension layer on Hard and Super Hard levels, a restrained pulse once
/// Ohmi worries about the moves, and a step back under the victory.
mixin SigGameplayMusic on SigGameplayFlow, SigGameplayResults {
  MusicScene get musicScene => MusicScene.play.copyWith(
    difficult: !isChallenge && prestige != LevelPrestige.normal,
    lowMoves: stage == PlayStage.play && ohmi.worried,
    ducked: stage == PlayStage.victory,
  );

  Widget withMusic(Widget child) => MusicScope(scene: musicScene, child: child);
}
