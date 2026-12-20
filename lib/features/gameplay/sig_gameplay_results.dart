import 'dart:async';
import 'dart:ui' show Color;

import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/cosmetic_looks.dart';
import 'package:snap_circuit/features/ads/ad_flow.dart';
import 'package:snap_circuit/features/cosmetics/cosmetic_providers.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/events/event_providers.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_flow.dart';
import 'package:snap_circuit/features/gameplay/tutorial_captions.dart';
import 'package:snap_circuit/game/board/board_scene.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/cosmetics/cosmetic_catalog.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/game/progression/player_events.dart';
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
    final count = ref.read(campaignProvider).value?.length ?? 0;
    if (!isChallenge) {
      _breaking = true;
      try {
        final opened = await beforeBreak();
        if (!mounted) return;
        // A screen just opened at this break (Power Charge): no ad too.
        if (!opened) {
          await interstitialAtBreak(ref, completedLevel: levelNumber);
        }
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
      prestige: prestige,
    )) {
      feedback.play(s);
    }
    lastWin = t;
  }

  /// How this win is presented: from the level's shipped difficulty.
  LevelPrestige get prestige => switch (level) {
    final def? => LevelPrestige.of(def.difficulty),
    null => LevelPrestige.normal,
  };

  /// The equipped victory effect (Phase 17.9): style and colours.
  (VictoryStyle, List<Color>) victoryLook(SignaturePalette p) =>
      CosmeticLooks.victory(
        ref
            .read(equippedCosmeticsProvider)
            .equippedIn(CosmeticCategory.victory),
        p,
      );

  /// The running power event's real progress for the victory sequence,
  /// e.g. "POWER REACTOR · 18 / 20"; null when no event is running.
  String? victoryEvent() {
    final player = ref.read(playerControllerProvider).value?.player;
    if (player == null) return null;
    final now = ref.read(clockProvider)();
    for (final v in player.eventViews(
      ref.read(eventConfigProvider),
      localDayAt(now),
      levels: ref.read(campaignProvider).value?.length ?? 100,
    )) {
      if (v.ended || v.complete) continue;
      final next = v.template.milestones
          .map((m) => m.target)
          .firstWhere((target) => target > v.value, orElse: () => v.value);
      return '${v.template.title} · ${v.value} / $next';
    }
    return null;
  }

  List<SigGoal> goals() {
    final s = scene;
    if (s == null) return const [];
    return [
      for (final r in s.puzzle.receivers)
        if (r.required)
          (
            device: s.modelOf(r),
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
