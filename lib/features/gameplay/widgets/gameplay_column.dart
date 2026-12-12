import 'package:flutter/material.dart';

import 'package:snap_circuit/app/theme/tokens/dimensions.dart';

/// The gameplay screen's vertical composition (DESIGN_SYSTEM §6): the
/// compact HUD, the board right below it, and the reserved booster region
/// at the bottom, within the safe area and the content width.
class GameplayColumn extends StatelessWidget {
  const GameplayColumn({required this.hud, required this.board, super.key});

  final Widget hud;
  final Widget board;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: LayoutTokens.maxContentWidth,
        ),
        child: Column(
          children: [
            hud,
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: Space.md),
                child: board,
              ),
            ),
            // Reserved for the five-booster toolbar (Phase 7). Empty on
            // purpose: no placeholder controls.
            const SizedBox(height: LayoutTokens.toolbarHeight),
          ],
        ),
      ),
    ),
  );
}
