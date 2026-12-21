import 'dart:async';

import 'package:snap_circuit/app/shell/progress_provider.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_flow.dart';
import 'package:snap_circuit/game/feel/ohmi_mood.dart';
import 'package:snap_circuit/game/feel/signature_moment.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/world_power.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_victory_world.dart';

/// Settling a finished attempt exactly once, then presenting it: the win
/// is saved at once and shown when the energy has arrived; Out of Moves
/// waits for the last rotation (GDD §8).
mixin SigGameplaySettle on SigGameplayFlow {
  String? _settling;

  void _afterSettle(double extra, void Function() run) {
    final g = game;
    final wait = calm || g == null
        ? 0.0
        : g.settleIn + SigMotion.rotate.inMicroseconds / 1e6 + extra;
    later(Duration(microseconds: (wait * 1e6).round()), run);
  }

  @override
  void settleWin(GameSession session) {
    if (_settling == session.attemptId) return;
    _settling = session.attemptId;
    stage = PlayStage.settling;
    ohmi = ohmi.react(OhmiSolved(movesLeft: session.movesLeft), clock.value);
    // The counter keeps what the player saw until the coins fly (P0).
    final player = ref.read(playerControllerProvider).value?.player;
    coinHold.hold(coinHold.shown(player?.wallet.balance ?? 0, 1));
    streakBefore = player?.overcharge.stage ?? 0;
    final view = isChallenge ? null : ref.read(progressViewProvider);
    final worldBefore = view == null
        ? null
        : WorldPower.of(view.completedIn, levelNumber);
    // Saved at once; shown when the energy has arrived.
    final saved = controller.settle();
    _afterSettle(0.15, () {
      game?.celebrate();
      later(calm ? Duration.zero : SigMotion.celebrate, () async {
        try {
          final outcome = await saved;
          if (!mounted) return;
          if (outcome case PlayerUpdated(
            :final state,
            settlement: final SettledWin w,
          )) {
            coinHold.settled(state.wallet.balance);
            setState(() {
              moments = SignatureMoments.pick(_factsOf(session, w));
              worldStep = _worldStep(worldBefore, w);
              victory = w;
              stage = PlayStage.victory;
              liftForFailure = false;
            });
            unawaited(lift.forward());
            win.forward(from: 0).whenCompleteOrCancel(() {
              if (mounted && stage == PlayStage.victory) onVictoryShown();
            });
          } else {
            setState(coinHold.release);
          }
        } on Exception catch (e) {
          _settling = null;
          if (mounted) setState(coinHold.release);
          report('Could not save your win', e);
        }
      });
    });
  }

  /// The Living World milestone a first clear reached (brief §12.3): the
  /// cleared count of this level's world goes up by one.
  WorldStep? _worldStep(WorldPower? before, SettledWin w) {
    if (before == null || w.previousBest > 0) return null;
    final after = WorldPower(before.cleared + 1);
    return switch (after.reachedSince(before)) {
      final m? => (reached: m, power: after),
      null => null,
    };
  }

  /// What this win earns as signature moments (brief §9): only claims
  /// the engine and the level data can prove.
  WinFacts _factsOf(GameSession s, SettledWin w) {
    final solution = level?.solution;
    final streak = w.streak;
    return WinFacts(
      stars: w.stars,
      movesUsed: s.movesUsed,
      movesLeft: s.movesLeft,
      boostersUsed: s.boostersUsed,
      undosUsed: s.undosUsed,
      shufflesUsed: s.shufflesUsed,
      minimumMoves: solution != null && solution.costIsProvenMinimum
          ? solution.cost
          : null,
      difficult: switch (level) {
        final def? => LevelPrestige.of(def.difficulty) != LevelPrestige.normal,
        null => false,
      },
      surge: attemptSurge,
      streakStage: streak?.state.stage ?? 0,
      streakAdvanced: streak?.advanced ?? false,
    );
  }

  @override
  void showFailure(GameSession session) {
    if (stage != PlayStage.play) return;
    stage = PlayStage.settling;
    _afterSettle(0.35, () {
      setState(() {
        stage = PlayStage.failure;
        liftForFailure = true;
      });
      feedback.play(SigSound.failure);
      unawaited(lift.forward());
      unawaited(fail.forward(from: 0));
    });
  }

  @override
  Future<void> settleThen(GameSession session, {required bool restart}) async {
    if (await settleAttempt(session) && restart && mounted) {
      await start(levelNumber);
    }
  }

  @override
  Future<bool> settleAttempt(GameSession session) async {
    if (_settling == session.attemptId) return false;
    _settling = session.attemptId;
    try {
      await controller.settle();
      return mounted;
    } on Exception catch (e) {
      _settling = null;
      report('Could not save progress', e);
      return false;
    }
  }
}
