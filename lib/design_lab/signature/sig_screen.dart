import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/design_lab/signature/sig_screen_state.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_boosters.dart';
import 'package:snap_circuit/shared/signature/sig_failure.dart';
import 'package:snap_circuit/shared/signature/sig_hud.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
import 'package:snap_circuit/shared/signature/sig_play_layout.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';

export 'package:snap_circuit/design_lab/signature/sig_screen_state.dart'
    show SigOverlay;

/// The design-lab gameplay harness (D-053) over the shared
/// [SigPlayLayout]. Lives and coins here are local preview values:
/// nothing reads or writes the production save.
class SigScreen extends StatefulWidget {
  const SigScreen({
    required this.palette,
    required this.scene,
    this.overlay = SigOverlay.none,
    this.lives = 5,
    this.coins = 240,
    this.tools,
    this.guide,
    this.selected,
    this.caption,
    this.heartLoss = 0,
    this.interactive = false,
    this.reducedMotion = false,
    this.feedback,
    this.onNext,
    super.key,
  });

  final SignaturePalette palette;
  final LabScene scene;
  final SigOverlay overlay;
  final int lives;
  final int coins;

  /// Booster tray preview; null hides the tray.
  final List<SigTool>? tools;
  final GridPosition? guide;
  final GridPosition? selected;
  final String? caption;

  /// Fixed heart-crack progress for a still of the heart-loss moment.
  final double heartLoss;
  final bool interactive;
  final bool reducedMotion;
  final SigFeedback? feedback;
  final VoidCallback? onNext;

  /// HUD and tray scale for an available height (see [SigPlayLayout]).
  static double chromeScale(double height) => SigPlayLayout.chromeScale(height);

  @override
  State<SigScreen> createState() => SigScreenState();
}

class SigScreenState extends State<SigScreen>
    with TickerProviderStateMixin, SigPlay {
  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return SigPlayLayout(
      palette: p,
      stackKey: stackKey,
      liftKey: liftKey,
      lift: lift,
      liftTransform: liftTransform,
      caption: captionText(),
      hud: ValueListenableBuilder<double>(
        valueListenable: clock,
        builder: (_, t, _) =>
            SigHud(palette: p, data: hudData(), time: t, coinKey: coinKey),
      ),
      board: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.interactive ? (d) => pressAt(d.localPosition) : null,
        onTapCancel: widget.interactive ? releasePress : null,
        onTapUp: widget.interactive ? (d) => tapAt(d.localPosition) : null,
        child: GameWidget(game: game),
      ),
      tray: widget.tools == null ? null : _tray(p),
      results: _results(p),
    );
  }

  Widget _tray(SignaturePalette p) {
    return IgnorePointer(
      ignoring: !widget.interactive,
      child: Semantics(
        label: 'Booster preview, inactive',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SigPreviewTag(palette: p),
            const SizedBox(height: 6),
            ValueListenableBuilder<double>(
              valueListenable: clock,
              builder: (_, t, _) => SigToolbar(
                palette: p,
                tools: trayTools(),
                time: t,
                onTap: widget.interactive ? toggleBooster : null,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  Widget _results(SignaturePalette p) => AnimatedBuilder(
    animation: Listenable.merge([win, fail, heart, clock]),
    builder: (context, _) {
      final showWin = phase == SigPhase.victory;
      final showFail = phase == SigPhase.failure || phase == SigPhase.heartLoss;
      if (!showWin && !showFail) return const SizedBox.shrink();
      final dim = showWin ? win.value.clamp(0.0, 0.13) / 0.13 : fail.value;
      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: showWin ? skipVictory : null,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      // The board is lifted clear of the panel, so the
                      // scrim only grounds the panel: the finished or
                      // failed circuit stays at full brightness.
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
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: showWin ? _victory(p) : _failure(p),
          ),
          if (showWin) Positioned.fill(child: _flight(p)),
        ],
      );
    },
  );

  Widget _victory(SignaturePalette p) => SigVictory(
    palette: p,
    t: win.value,
    level: scene.level.number,
    stars: stars,
    movesUsed: scene.movesUsed,
    moveBudget: scene.level.moveBudget,
    goals: goals(),
    reward: reward,
    time: clock.value,
    onNext: widget.onNext == null
        ? null
        : () {
            widget.feedback?.play(SigSound.ui);
            widget.onNext?.call();
          },
    onReplay: restart,
  );

  Widget _failure(SignaturePalette p) => SigFailure(
    palette: p,
    t: fail.value,
    goals: goals(),
    lives: lives,
    time: clock.value,
    onRetry: widget.interactive ? retry : () {},
  );

  Widget _flight(SignaturePalette p) {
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
      to: coinTarget() ?? Offset(size.width - 40, 40),
    );
  }
}
