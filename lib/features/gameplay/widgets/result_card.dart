import 'package:flutter/material.dart';

import 'package:snap_circuit/app/theme/app_typography.dart';
import 'package:snap_circuit/app/theme/snap_colors.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';

/// Compact result card docked over the booster region (DESIGN_SYSTEM §6):
/// the board stays visible above it. A transparent barrier keeps taps off
/// the board; [onBarrierTap] lets a celebration be skipped.
class ResultCard extends StatelessWidget {
  const ResultCard({
    required this.accent,
    required this.title,
    required this.children,
    this.subtitle,
    this.onBarrierTap,
    this.dim = false,
    super.key,
  });

  /// Colour of the title and the top edge.
  final Color accent;
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final VoidCallback? onBarrierTap;

  /// Dims the board (no lives: there is nothing to play).
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final c = context.snapColors;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onBarrierTap,
            child: dim ? ColoredBox(color: c.scrim) : null,
          ),
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.lg,
                0,
                Space.lg,
                Space.lg,
              ),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Motion.resolve(Motion.standard, reduceMotion: reduce),
                curve: Motion.standardCurve,
                builder: (context, t, child) => Opacity(
                  opacity: t.clamp(0, 1),
                  child: Transform.translate(
                    offset: Offset(0, Space.xl * (1 - t)),
                    child: child,
                  ),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: LayoutTokens.panelMaxWidth,
                  ),
                  child: _card(context, c),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _card(BuildContext context, SnapColors c) => Material(
    color: c.surface,
    elevation: 6,
    shadowColor: c.scrim,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radii.panel),
      side: BorderSide(color: c.border),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: Space.xs,
          child: ColoredBox(color: accent),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.lg,
            Space.md,
            Space.lg,
            Space.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(color: c.textPrimary),
              ),
              if (subtitle case final s?) ...[
                const SizedBox(height: Space.xs),
                Text(
                  s,
                  textAlign: TextAlign.center,
                  style: AppTypography.hudLabel.copyWith(color: c.textMuted),
                ),
              ],
              const SizedBox(height: Space.md),
              ...children,
            ],
          ),
        ),
      ],
    ),
  );
}

/// The main action of a result card.
class ResultPrimary extends StatelessWidget {
  const ResultPrimary({
    required this.label,
    required this.onPressed,
    this.color,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: color,
      minimumSize: const Size.fromHeight(LayoutTokens.minTouchTarget),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.button),
      ),
    ),
    child: Text(label),
  );
}

/// A secondary action of a result card.
class ResultSecondary extends StatelessWidget {
  const ResultSecondary({
    required this.label,
    required this.onPressed,
    super.key,
  });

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

/// A small "LABEL value" statistic for result cards.
class ResultStat extends StatelessWidget {
  const ResultStat({required this.label, required this.value, super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.snapColors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: AppTypography.hudLabel.copyWith(color: c.textMuted)),
        Text(
          value,
          style: AppTypography.numeral.copyWith(
            fontSize: HudTokens.countNumeral,
            color: c.textPrimary,
          ),
        ),
      ],
    );
  }
}
