import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/player_state.dart';

import '../progression/player_fixtures.dart';

/// A player mid-attempt on level 3 with history, after winning level 1–2.
PlayerState midAttemptPlayer() {
  const config = EconomyConfig.standard;
  final campaign = smallCampaign();
  var p = PlayerState.initial(config, nowMs: 1000);
  for (var n = 1; n <= 2; n++) {
    p = _updated(p.startLevel(campaign, n, config, nowMs: 2000));
    final level = campaign.levels[n - 1];
    p = _updated(p.updateSession(playWitness(p.active!, level)));
    p = _updated(p.settle(campaign, config, nowMs: 3000));
  }
  p = _updated(p.startLevel(campaign, 3, config, nowMs: 4000));
  var session = p.active!;
  final cell = firstRotatable(session.puzzle.board);
  session = accepted(session.rotate(cell));
  session = accepted(session.armFreeTurn());
  session = accepted(session.rotate(cell));
  session = accepted(session.pause());
  return _updated(p.updateSession(session));
}

PlayerState _updated(PlayerOutcome o) => switch (o) {
  PlayerUpdated(:final state) => state,
  PlayerRejected(:final reason) => throw StateError('$reason'),
};
