import 'dart:async';

import 'package:flame/game.dart' show GameWidget;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_ads.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_boosters.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_celebrations.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_connection.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_flow.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_input.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_music.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_ohmi.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_recovery.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_results.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_settle.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/game/board/sig_board_game.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/shared/signature/sig_boosters.dart';
import 'package:snap_circuit/shared/signature/sig_circuit_complete.dart';
import 'package:snap_circuit/shared/signature/sig_failure.dart';
import 'package:snap_circuit/shared/signature/sig_hud.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
import 'package:snap_circuit/shared/signature/sig_panels.dart';
import 'package:snap_circuit/shared/signature/sig_play_layout.dart';
import 'package:snap_circuit/shared/signature/sig_result_lift.dart';
import 'package:snap_circuit/shared/signature/sig_still.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';
import 'package:snap_circuit/shared/signature/sig_victory_beats.dart';
import 'package:snap_circuit/shared/signature/sig_victory_moment.dart';

/// The production gameplay screen in the approved Signature design
/// (D-055). It opens campaign [level], or resumes the saved attempt.
class SigGameplayScreen extends ConsumerStatefulWidget {
  const SigGameplayScreen({required this.level, super.key});

  final int level;

  @override
  ConsumerState<SigGameplayScreen> createState() => _SigGameplayScreenState();
}

class _SigGameplayScreenState extends ConsumerState<SigGameplayScreen>
    with
        TickerProviderStateMixin,
        SigGameplayFlow,
        SigGameplayInput,
        SigGameplaySettle,
        SigGameplayResults,
        SigGameplayBoosters,
        SigGameplayAds,
        SigGameplayCelebrations,
        SigGameplayConnection,
        SigGameplayRecovery,
        SigGameplayMusic {
  bool get _canPause =>
      stage == PlayStage.play ||
      stage == PlayStage.failure ||
      stage == PlayStage.victory;

  void _openPause() {
    if (!_canPause || paused) return;
    feedback.play(SigSound.ui);
    setState(() => paused = true);
  }

  void _back() {
    if (paused) {
      setState(() => paused = false);
    } else if (_canPause && stage != PlayStage.victory) {
      _openPause();
    } else {
      exit();
    }
  }

  LivesState _lives(PlayerState player) {
    final config = ref.read(economyConfigProvider);
    return player.lives.refresh(
      nowMs: ref.read(clockProvider)(),
      max: config.maxLives,
      regen: config.lifeRegen,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(preferencesControllerProvider);
    syncPresentation();
    final p = palette;
    final player = ref.watch(playerControllerProvider).value?.player;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) => didPop ? null : _back(),
      child: Scaffold(
        backgroundColor: p.backgroundTop,
        body: player == null ? SigBackdrop(palette: p) : _content(p, player),
      ),
    );
  }

  Widget _content(SignaturePalette p, PlayerState player) {
    final g = game;
    return Stack(
      children: [
        if (g == null)
          Positioned.fill(child: SigBackdrop(palette: p))
        else
          Positioned.fill(child: withMusic(_play(p, player, g))),
        if (paused)
          Positioned.fill(
            child: SigPause(
              palette: p,
              behind: const SizedBox.shrink(),
              costsLife: player.active?.meaningfulAction ?? false,
              onResume: () => setState(() => paused = false),
              onRestart: () => stage == PlayStage.victory
                  ? setState(() {
                      paused = false;
                      replay();
                    })
                  : unawaited(leave(restart: true)),
              onMenu: () => stage == PlayStage.victory
                  ? exit()
                  : unawaited(leave(restart: false)),
            ),
          ),
        if (stage == PlayStage.noLives)
          Positioned.fill(child: _outOfLives(p, player)),
      ],
    );
  }

  Widget _play(SignaturePalette p, PlayerState player, SigBoardGame g) {
    return SigPlayLayout(
      still: calm,
      palette: p,
      stackKey: stackKey,
      liftKey: liftKey,
      lift: lift,
      liftTransform: (area, below, inset) {
        final s = scene;
        return s == null
            ? Matrix4.identity()
            : SigResultLift.forBoard(
                s,
                area,
                below,
                inset,
                failure: liftForFailure,
                k: lift.value,
              );
      },
      caption: caption(),
      companion: SigGameplayOhmi.builder(
        scene: stage == PlayStage.play || stage == PlayStage.settling
            ? scene
            : null,
        state: ohmi,
        time: clock,
        still: calm,
      ),
      hud: SigStill(
        child: ValueListenableBuilder<double>(
          valueListenable: clock,
          builder: (_, t, _) => SigHud(
            palette: p,
            data: _hudData(player),
            time: t,
            coinKey: coinKey,
            movesKey: movesKey,
            onPause: _canPause ? _openPause : null,
          ),
        ),
      ),
      board: Semantics(
        label: 'Circuit board. Tap a tile to rotate it.',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => pressAt(d.localPosition),
          onTapCancel: releasePress,
          onTapUp: (d) => tapAt(d.localPosition),
          child: GameWidget(key: ObjectKey(g), game: g),
        ),
      ),
      tray: SigStill(child: _tray(p)),
      results: _results(p, player),
    );
  }

  SigHudData _hudData(PlayerState player) {
    final config = ref.read(economyConfigProvider);
    final s = shown;
    return SigHudData(
      level: levelNumber,
      lives: _lives(player).count,
      maxLives: config.maxLives,
      heartLoss: stage == PlayStage.heartLoss ? heart.value : 0,
      coins: coinHold.shown(
        player.wallet.balance,
        victory == null ? 0 : SigVictoryBeats.flown(win.value),
      ),
      movesLeft: s?.movesLeft ?? 0,
      moveBudget: s?.moveBudget ?? 0,
      goals: goals(),
      movesCharge: movesCharge,
      movesGained: movesGained,
    );
  }

  /// The five boosters (GDD §12); the tag above them (instructions, notes,
  /// tutorial) always keeps its space so the board never shifts.
  Widget _tray(SignaturePalette p) {
    final tag = trayTag();
    return Semantics(
      container: true,
      label: 'Boosters',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            child: Opacity(
              opacity: tag == null ? 0 : 1,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SigPreviewTag(
                  palette: p,
                  text: tag ?? ' ',
                  colour: hammerArmed || (shown?.freeTurnArmed ?? false)
                      ? p.hint
                      : p.warning,
                ),
              ),
            ),
          ),
          const Flexible(child: SizedBox(height: 6)), // yields to big text
          ValueListenableBuilder<double>(
            valueListenable: clock,
            builder: (_, t, _) => SigToolbar(
              palette: p,
              time: t,
              tools: tools(),
              onTap: stage == PlayStage.play && !paused ? onBooster : null,
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _results(SignaturePalette p, PlayerState player) => AnimatedBuilder(
    animation: Listenable.merge([win, fail, heart, clock, gain]),
    builder: (context, _) {
      final w = victory;
      final showWin = stage == PlayStage.victory && w != null;
      final showFail =
          stage == PlayStage.failure || stage == PlayStage.heartLoss;
      if (!showWin && !showFail) return movesTransfer(p);
      final dim = showWin ? win.value.clamp(0.0, 0.13) / 0.13 : fail.value;
      final s = shown;
      return Stack(
        children: [
          Positioned.fill(
            // Catches taps only to skip a running victory sequence; then
            // the HUD (pause) stays reachable.
            child: IgnorePointer(
              // NEXT works the moment it appears (brief §10.1 step 10).
              ignoring: !(showWin && win.value < SigVictoryTimeline.nextStart),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: skipVictory,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          p.scrim.withValues(alpha: 0),
                          p.scrim.withValues(alpha: 0),
                          p.scrim.withValues(alpha: p.scrim.a * 0.6 * dim),
                        ],
                        stops: const [0, 0.6, 1],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (showWin)
            Positioned.fill(
              child: SigCircuitComplete(
                palette: p,
                t: win.value,
                prestige: prestige,
                event: victoryEvent(),
                style: victoryLook(p).$1,
                colours: victoryLook(p).$2,
                clearTop: MediaQuery.paddingOf(context).top + SigHud.height,
                clearBottom:
                    SigVictory.panelHeight +
                    SigVictory.starOverhang +
                    MediaQuery.paddingOf(context).bottom,
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: showWin
                ? SigVictory(
                    palette: p,
                    t: win.value,
                    level: levelNumber,
                    stars: w.stars,
                    movesUsed: s?.movesUsed ?? 0,
                    moveBudget: s?.moveBudget ?? 0,
                    goals: goals(),
                    reward: w.coins,
                    newBest: w.previousBest > 0 && w.stars > w.previousBest,
                    time: clock.value,
                    prestige: prestige,
                    variant: victoryVariant(
                      moments,
                      p,
                      milestone: worldStep != null,
                    ),
                    onNext: next,
                    onReplay: replay,
                    still: calm,
                    isLast:
                        levelNumber > 0 &&
                        levelNumber >=
                            (ref.watch(campaignProvider).value?.length ?? 0),
                  )
                : SigFailure(
                    palette: p,
                    still: calm,
                    t: fail.value,
                    goals: goals(),
                    // The life is spent on retry; show the count before it.
                    lives:
                        _lives(player).count +
                        (stage == PlayStage.heartLoss ? 1 : 0),
                    maxLives: ref.read(economyConfigProvider).maxLives,
                    time: clock.value,
                    onRetry: stage == PlayStage.failure
                        ? () => unawaited(retry())
                        : null,
                    recovery: recoveryOptions(player),
                    heartLoss: stage == PlayStage.heartLoss ? heart.value : 0,
                  ),
          ),
          if (showWin) ...[
            victoryMoment(p, player),
            Positioned.fill(child: coinFlight(p)),
          ],
        ],
      );
    },
  );

  Widget _outOfLives(SignaturePalette p, PlayerState player) {
    final config = ref.read(economyConfigProvider);
    return ValueListenableBuilder<double>(
      valueListenable: clock,
      builder: (_, _, _) {
        final now = ref.read(clockProvider)();
        final lives = _lives(player);
        return SigOutOfLives(
          palette: p,
          behind: const SizedBox.shrink(),
          lives: lives.count,
          maxLives: config.maxLives,
          millisUntilNext: lives.millisUntilNext(
            nowMs: now,
            max: config.maxLives,
            regen: config.lifeRegen,
          ),
          regen: config.lifeRegen,
          onMenu: () => exit(),
          onPlay: lives.count > 0 ? () => unawaited(start(levelNumber)) : null,
          onWatchAd: lives.count < config.maxLives && adLifeOffered
              ? () => unawaited(lifeFromAd())
              : null,
        );
      },
    );
  }
}
