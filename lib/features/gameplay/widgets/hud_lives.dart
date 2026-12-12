import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:snap_circuit/app/theme/app_typography.dart';
import 'package:snap_circuit/app/theme/snap_colors.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';

/// Heart pips for the lives (no redundant "5/5"). When [lives] actually
/// drops, the lost heart pops, cracks and fades, and a "-1 LIFE" tag rises:
/// the feedback is driven by the real deduction, never by the dialog.
class HudLives extends StatefulWidget {
  const HudLives({required this.lives, required this.max, super.key});

  static const Key lossKey = Key('hud.lifeLoss');

  final int lives;
  final int max;

  @override
  State<HudLives> createState() => _HudLivesState();
}

class _HudLivesState extends State<HudLives>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loss = AnimationController(
    vsync: this,
    duration: Motion.heartLoss,
  );
  int? _lostIndex;

  @override
  void didUpdateWidget(HudLives old) {
    super.didUpdateWidget(old);
    if (widget.lives < old.lives) {
      _lostIndex = widget.lives;
      final reduce = MediaQuery.disableAnimationsOf(context);
      _loss.duration = Motion.resolve(Motion.heartLoss, reduceMotion: reduce);
      _loss.forward(from: 0).whenComplete(() {
        if (mounted) setState(() => _lostIndex = null);
      });
    }
  }

  @override
  void dispose() {
    _loss.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.snapColors;
    final empty = c.textMuted.withValues(alpha: 0.3);
    return Semantics(
      label: '${widget.lives} of ${widget.max} lives',
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _loss,
        builder: (context, _) {
          final t = _loss.value;
          final lost = _lostIndex;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < widget.max; i++)
                    if (i == lost && _loss.isAnimating)
                      _lostHeart(t, c.danger, empty)
                    else
                      Icon(
                        Icons.favorite_rounded,
                        size: HudTokens.heartPip,
                        color: i < widget.lives ? c.danger : empty,
                      ),
                ],
              ),
              if (lost != null && _loss.isAnimating)
                Positioned(
                  key: HudLives.lossKey,
                  left: lost * HudTokens.heartPip - Space.sm,
                  top: -Space.md - Space.lg * t,
                  child: Opacity(
                    opacity: (1 - t).clamp(0, 1),
                    child: Text(
                      '-1 LIFE',
                      style: AppTypography.hudLabel.copyWith(color: c.danger),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Pop, crack (a slight tilt), then fade to the empty pip.
  Widget _lostHeart(double t, Color full, Color empty) {
    final pop = t < 0.25
        ? 1 + 0.5 * (t / 0.25)
        : 1.5 - 0.5 * ((t - 0.25) / 0.75);
    final tilt = math.sin(t * math.pi * 4) * 0.25 * (1 - t);
    return Transform.rotate(
      angle: tilt,
      child: Transform.scale(
        scale: pop,
        child: Icon(
          t < 0.35 ? Icons.favorite_rounded : Icons.heart_broken_rounded,
          size: HudTokens.heartPip,
          color: Color.lerp(full, empty, ((t - 0.35) / 0.65).clamp(0, 1)),
        ),
      ),
    );
  }
}
