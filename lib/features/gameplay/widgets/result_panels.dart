import 'package:flutter/material.dart';

import 'package:snap_circuit/app/theme/app_typography.dart';
import 'package:snap_circuit/app/theme/snap_colors.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/features/gameplay/widgets/hud_icons.dart';

/// Shared panel chrome: a scrim, a card with a coloured header band, and
/// an entrance animation (DESIGN_SYSTEM §6, Motion.emphasized).
class _Panel extends StatelessWidget {
  const _Panel({
    required this.band,
    required this.onBand,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final Color band;
  final Color onBand;
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.snapColors;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return ColoredBox(
      color: c.scrim,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(Space.xl),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Motion.resolve(Motion.emphasized, reduceMotion: reduce),
              curve: Motion.emphasizedCurve,
              builder: (context, t, child) => Opacity(
                opacity: t.clamp(0, 1),
                child: Transform.scale(scale: 0.92 + 0.08 * t, child: child),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: LayoutTokens.panelMaxWidth,
                ),
                child: Material(
                  color: c.surface,
                  clipBehavior: Clip.antiAlias,
                  borderRadius: BorderRadius.circular(Radii.panel),
                  elevation: 8,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ColoredBox(
                        color: band,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: Space.lg,
                            horizontal: Space.xl,
                          ),
                          child: Column(
                            children: [
                              Text(
                                title,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.headlineLarge
                                    ?.copyWith(color: onBand),
                              ),
                              const SizedBox(height: Space.xs),
                              Text(
                                subtitle,
                                textAlign: TextAlign.center,
                                style: AppTypography.hudLabel.copyWith(
                                  color: onBand,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(Space.xl),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: children,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Primary extends StatelessWidget {
  const _Primary({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(LayoutTokens.minTouchTarget),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.button),
      ),
    ),
    child: Text(label),
  );
}

class _Secondary extends StatelessWidget {
  const _Secondary({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: context.snapColors.textPrimary,
      side: BorderSide(color: context.snapColors.border),
      minimumSize: const Size.fromHeight(LayoutTokens.minTouchTarget),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.button),
      ),
    ),
    child: Text(label),
  );
}

/// "LEVEL COMPLETE" with stars and the reward already saved (GDD §7).
class VictoryPanel extends StatelessWidget {
  const VictoryPanel({
    required this.stars,
    required this.coins,
    required this.devices,
    required this.onNext,
    required this.onReplay,
    super.key,
  });

  static const Key nextKey = Key('victory.next');
  static const Key replayKey = Key('victory.replay');

  final int stars;
  final int coins;
  final int devices;
  final VoidCallback? onNext;
  final VoidCallback onReplay;

  @override
  Widget build(BuildContext context) {
    final c = context.snapColors;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return _Panel(
      band: c.primary,
      onBand: c.onPrimary,
      title: 'LEVEL COMPLETE!',
      subtitle: 'ALL SYSTEMS ONLINE',
      children: [
        Semantics(
          label: '$stars of 3 stars',
          excludeSemantics: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 3; i++)
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: Motion.resolve(
                    Motion.reward * (1 + i * 0.4),
                    reduceMotion: reduce,
                  ),
                  curve: Curves.elasticOut,
                  builder: (context, t, child) =>
                      Transform.scale(scale: t, child: child),
                  child: Icon(
                    Icons.star_rounded,
                    size: HudTokens.panelIcon,
                    color: i < stars
                        ? c.reward
                        : c.textMuted.withValues(alpha: 0.3),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        Text(
          '$devices/$devices devices powered',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: Space.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CoinIcon(),
            const SizedBox(width: Space.sm),
            Text(
              coins > 0 ? '+$coins' : 'No new coins',
              style: AppTypography.numeral.copyWith(
                fontSize: HudTokens.coinNumeral,
                color: c.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.xl),
        if (onNext != null) ...[
          _Primary(key: nextKey, label: 'Next level', onPressed: onNext),
          const SizedBox(height: Space.sm),
        ],
        _Secondary(key: replayKey, label: 'Replay', onPressed: onReplay),
      ],
    );
  }
}

/// "OUT OF MOVES": the dialog alone costs nothing; retrying finalises the
/// failure (one life) and starts a fresh attempt (GDD §8).
class OutOfMovesPanel extends StatelessWidget {
  const OutOfMovesPanel({
    required this.powered,
    required this.total,
    required this.lives,
    required this.onRetry,
    super.key,
  });

  static const Key retryKey = Key('outOfMoves.retry');

  final int powered;
  final int total;
  final int lives;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.snapColors;
    return _Panel(
      band: c.dangerSurface,
      onBand: c.onPrimary,
      title: 'OUT OF MOVES',
      subtitle: '$powered OF $total DEVICES POWERED',
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.favorite_rounded, color: c.danger),
            const SizedBox(width: Space.sm),
            Flexible(
              child: Text(
                '$lives ${lives == 1 ? 'life' : 'lives'} left · Retry costs 1',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.xl),
        _Primary(key: retryKey, label: 'Retry level', onPressed: onRetry),
      ],
    );
  }
}

/// No lives: a live countdown to the next heart; never a forced purchase.
class NoLivesPanel extends StatelessWidget {
  const NoLivesPanel({
    required this.millisUntilNext,
    required this.onRetry,
    super.key,
  });

  final int? millisUntilNext;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.snapColors;
    final ms = millisUntilNext ?? 0;
    final m = (ms ~/ 60000).toString().padLeft(2, '0');
    final s = ((ms ~/ 1000) % 60).toString().padLeft(2, '0');
    return _Panel(
      band: c.dangerSurface,
      onBand: c.onPrimary,
      title: 'OUT OF LIVES',
      subtitle: 'NEXT LIFE IN $m:$s',
      children: [
        Text(
          'Lives refill over time, even while the game is closed.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: Space.xl),
        _Primary(label: 'Play', onPressed: onRetry),
      ],
    );
  }
}
