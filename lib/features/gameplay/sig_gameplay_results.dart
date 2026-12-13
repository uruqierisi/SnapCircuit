import 'dart:async';

import 'package:snap_circuit/features/ads/ad_flow.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_flow.dart';
import 'package:snap_circuit/features/gameplay/tutorial_captions.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/shared/signature/sig_hud.dart';
import 'package:snap_circuit/shared/signature/sig_victory_beats.dart';

/// What the player does with a result: retry, leave, next, replay, and
/// the victory sequence's sounds. Settling stays in [SigGameplayFlow].
mixin SigGameplayResults on SigGameplayFlow {
  /// Retry after Out of Moves: the attempt fails (one life, saved), the
  /// heart cracks, then the level restarts.
  Future<void> retry() async {
    final session = shown;
    if (session == null || stage != PlayStage.failure) return;
    setState(() => stage = PlayStage.heartLoss);
    controller.play((s) => s.finalizeFailure());
    if (!await settleAttempt(session)) return;
    // A daily challenge costs no life, so no heart breaks.
    if (!isChallenge) {
      feedback.play(SigSound.heartLoss);
      await heart.forward(from: 0);
    }
    if (mounted) await start(levelNumber);
  }

  /// Leaves the attempt (GDD §8: free before the first move, one life
  /// after it), then restarts the level or returns to the menu.
  Future<void> leave({required bool restart}) async {
    final session = ref.read(playerControllerProvider).value?.player.active;
    setState(() => paused = false);
    if (session != null) {
      final cost = session.meaningfulAction;
      controller.play((s) => s.leave());
      if (!await settleAttempt(session)) return;
      if (cost && !isChallenge) feedback.play(SigSound.heartLoss);
    }
    if (!mounted) return;
    if (restart) {
      await start(levelNumber);
    } else {
      exit();
    }
  }

  /// NEXT: the following level, or the menu after the last one. This
  /// is the only natural break where an interstitial may show (GDD §16,
  /// Phase 11): after a completed campaign level, before the next starts.
  void next() {
    if (_breaking) return;
    feedback.play(SigSound.ui);
    unawaited(_nextAfterBreak());
  }

  bool _breaking = false;

  Future<void> _nextAfterBreak() async {
    final count = ref.read(campaignProvider).value?.levels.length ?? 0;
    if (!isChallenge) {
      _breaking = true;
      try {
        await beforeBreak();
        if (!mounted) return;
        await interstitialAtBreak(ref, completedLevel: levelNumber);
      } finally {
        _breaking = false;
      }
      if (!mounted) return;
    }
    if (!isChallenge && levelNumber < count) {
      await start(levelNumber + 1);
    } else {
      exit();
    }
  }

  void replay() => unawaited(start(levelNumber));

  /// Jumps to the end of the victory sequence (rewards are already saved).
  void skipVictory() {
    if (win.isAnimating) {
      lastWin = 1;
      setState(() => win.value = 1);
    }
  }

  @override
  void onWinTick() {
    final w = victory;
    if (w == null) return;
    final t = win.value;
    for (final s in SigVictoryBeats.between(
      lastWin,
      t,
      stars: w.stars,
      reward: w.coins,
    )) {
      feedback.play(s);
    }
    lastWin = t;
  }

  List<SigGoal> goals() {
    final s = scene;
    if (s == null) return const [];
    return [
      for (final r in s.puzzle.receivers)
        if (r.required)
          (
            device: DeviceModel.fromKind(r.kind),
            channel: r.channel.value,
            powered: s.analysis.receiverState(r.id) == ReceiverState.powered,
          ),
    ];
  }

  String? caption() {
    final s = shown;
    if (stage != PlayStage.play || s == null || s.movesUsed > 0) return null;
    return TutorialCaptions.forKey(level?.tutorial);
  }
}
