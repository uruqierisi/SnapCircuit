import 'package:flutter/material.dart';

import 'package:snap_circuit/app/theme/app_typography.dart';
import 'package:snap_circuit/app/theme/snap_colors.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';

/// A coaching capsule under the board on tutorial levels.
class TutorialCaption extends StatelessWidget {
  const TutorialCaption(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.snapColors;
    return Center(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.primary,
          borderRadius: BorderRadius.circular(LayoutTokens.minTouchTarget),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.lg,
            vertical: Space.sm,
          ),
          child: Text(
            text,
            style: AppTypography.hudLabel.copyWith(
              color: c.onPrimary,
              fontSize: HudTokens.statusLabel - 2,
            ),
          ),
        ),
      ),
    );
  }
}
