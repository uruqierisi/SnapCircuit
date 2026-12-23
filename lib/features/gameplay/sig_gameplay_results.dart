import 'dart:async';

import 'package:flutter/widgets.dart';

import 'package:snap_circuit/app/shell/progress_provider.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/cosmetic_looks.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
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
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/economy/overcharge_config.dart';
import 'package:snap_circuit/game/energy/energy_kind.dart';
import 'package:snap_circuit/game/feel/ohmi_mood.dart';
import 'package:snap_circuit/game/feel/retry_life_display.dart';
import 'package:snap_circuit/game/feel/signature_moment.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/game/progression/player_events.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/shared/signature/sig_hud.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';
import 'package:snap_circuit/shared/signature/sig_victory_beats.dart';
import 'package:snap_circuit/shared/signature/sig_victory_moment.dart';
import 'package:snap_circuit/shared/signature/sig_victory_world.dart';

/// What the player does with a result: retry, leave, next, replay, and
/// the victory sequence's sounds. Settling stays in [SigGameplayFlow].
mixin SigGameplayResults on SigGameplayFlow {
  /// The lives counts shown while Retry pays (null outside a retry).
  RetryLifeDisplay? retryLives;

  /// The player's lives now, with regeneration applied.
  LivesState livesOf(PlayerState player) {
    final config = ref.read(economyConfigProvider);
    return player.lives.refresh(
      nowMs: ref.read(clockProvider)(),
      max: config.maxLives,
      regen: config.lifeRegen,
    );
  }

  /// HUD lives: during a retry the snapshot, never the save mid-way.
  int hudLives(PlayerState player) {
    final hold = retryLives;
    return stage == PlayStage.heartLoss && hold != null
        ? hold.hudCount(heart.value)
        : livesOf(player).count;
  }

  /// Out of Moves lives: the count the retry is paid from.
  int panelLives(PlayerState player) {
    final hold = retryLives;
    return stage == PlayStage.heartLoss && hold != null
        ? hold.panelLives
        : livesOf(player).count;
  }

  /// Retry after Out of Moves: the attempt fails (one life, saved), the
  /// heart cracks, then the level restarts. The counts shown come from a
  /// snapshot taken here (Phase 18F.1 §7), so they never flicker while the
  /// save lands.
  Future<void> retry() async {
    final session = shown;
    final player = ref.read(playerControllerProvider).value?.player;
    if (session == null || player == null || stage != PlayStage.failure) {
      return;
    }
    setState(() {
      retryLives = RetryLifeDisplay(
        before: livesOf(player).count,
        costsLife: !isChallenge,
      );
      stage = PlayStage.heartLoss;
    });
    controller.play((s) => s.finalizeFailure());
    if (!await settleAttempt(session)) {
      // Not saved: back to Out of Moves so Retry can be tried again.
      if (mounted && stage == PlayStage.heartLoss) {
        setState(() {
          stage = PlayStage.failure;
          retryLives = null;
        });
      }
      return;
    }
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
    final primary = moments?.primary;
    const at = SigMomentTimeline.momentStart;
    bool crossed(double at) => lastWin < at && t >= at;
    if (primary != null && crossed(at)) feedback.play(momentSound(primary));
    if (worldStep != null && crossed(SigVictoryWorld.start)) {
      feedback.play(SigSound.worldLight);
    }
    // A growing streak chimes as its cell fills (OVERCHARGED has its own).
    final streak = w.streak;
    if (streak != null &&
        streak.advanced &&
        streakShown &&
        primary != SignatureMoment.overcharged &&
        crossed(SigMomentTimeline.streakStart)) {
      feedback.play(SigSound.streakStep);
    }
    lastWin = t;
  }

  /// The win's signature moment and the OVERCHARGE meter (Phase 18F),
  /// just above the victory panel, clear of its buttons.
  Widget victoryMoment(SignaturePalette p, PlayerState player) {
    final pick = moments;
    final w = victory;
    if (pick == null || w == null || isChallenge) {
      // Positioned, so the results stack keeps its full size.
      return const Positioned(left: 0, bottom: 0, child: SizedBox.shrink());
    }
    return Positioned(
      left: Space.lg,
      right: Space.lg,
      bottom:
          SigVictory.panelHeight +
          SigVictory.starOverhang +
          MediaQuery.paddingOf(context).bottom +
          Space.sm,
      child: Center(
        child: SigVictoryMoment(
          palette: p,
          t: win.value,
          pick: pick,
          streak: player.overcharge,
          before: streakBefore,
          grant: w.streak?.grant,
          capped: w.streak?.capped,
          owned: switch (w.streak?.grant) {
            final b? => player.inventory.count(b),
            null => null,
          },
          world: worldStep,
          showStreak: streakShown,
          preview: energyPreview,
          still: calm,
        ),
      ),
    );
  }

  /// Room the board lift keeps free for the victory moment (Phase 18F.1
  /// §9.2: the headline never covers a tile or a device).
  double get momentBand {
    final pick = moments;
    final player = ref.read(playerControllerProvider).value?.player;
    if (victory == null || pick == null || isChallenge || player == null) {
      return 0;
    }
    return SigVictoryMoment.visible(
          pick: pick,
          showStreak: streakShown,
          streak: player.overcharge.streak,
          before: streakBefore,
          world: worldStep,
          preview: energyPreview,
        )
        ? SigVictoryMoment.band
        : 0;
  }

  /// The meter is introduced from [OverchargeConfig.introLevel].
  bool get streakShown => OverchargeConfig.standard.shows(levelNumber - 1);

  /// The coins flying from the panel to the HUD counter.
  Widget coinFlight(SignaturePalette p) {
    if ((victory?.coins ?? 0) == 0) return const SizedBox.shrink();
    final k = SigVictoryTimeline.phase(
      win.value,
      SigVictoryTimeline.coinStart,
      SigVictoryTimeline.coinEnd,
    );
    final size = MediaQuery.sizeOf(context);
    return SigCoinFlight(
      palette: p,
      k: k,
      from: Offset(size.width / 2, size.height - SigVictory.panelHeight * 0.45),
      to: _coinTarget() ?? Offset(size.width - 40, 40),
    );
  }

  Offset? _coinTarget() {
    final box = coinKey.currentContext?.findRenderObject();
    final stack = stackKey.currentContext?.findRenderObject();
    if (box is! RenderBox || stack is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset(13, box.size.height / 2), ancestor: stack);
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
    if (discovery case final kind?) return 'NEW ENERGY · ${kind.label}';
    return TutorialCaptions.forKey(level?.tutorial);
  }

  /// The level whose discovery was greeted, so a retry does not repeat it.
  int? _greeted;

  @override
  void onFreshAttempt() {
    if (discovery == null || _greeted == levelNumber) return;
    _greeted = levelNumber;
    ohmi = ohmi.react(const OhmiDiscovery(), clock.value);
    feedback.play(SigSound.momentAccent);
  }

  /// The identity this level shows for the first time, on its first
  /// clear only (brief §15: Plasma Green on 21 is a discovery).
  EnergyKind? get discovery {
    if (isChallenge) return null;
    final seen = ref.read(progressViewProvider)?.starsOf(levelNumber) ?? 0;
    return seen > 0 ? null : EnergyKind.discoveredAt(levelNumber);
  }

  /// A preview on the first-clear victory of the level before a new
  /// identity: the player learns what the next level brings.
  String? get energyPreview {
    if (isChallenge || (victory?.previousBest ?? 1) > 0) return null;
    final next = EnergyKind.discoveredAfter(levelNumber);
    return next == null ? null : 'NEXT LEVEL · NEW ENERGY: ${next.label}';
  }
}
