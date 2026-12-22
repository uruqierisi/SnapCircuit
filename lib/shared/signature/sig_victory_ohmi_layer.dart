import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';
import 'package:snap_circuit/shared/signature/sig_victory_moment.dart';
import 'package:snap_circuit/shared/signature/sig_victory_ohmi.dart';

/// Where the victory Ohmi goes for a panel [width] (Phase 18F.1 §10.1).
///
/// Ohmi is never cut off by the panel. When the band beside the ribbon is
/// wide enough, the whole cheering Ohmi stands in front of the panel's
/// left edge; otherwise a deliberately framed portrait badge sits on the
/// rim beside the left star; when even that does not fit, no Ohmi is
/// shown (the stars, ribbon, devices and rewards always stay clear).
final class VictoryOhmiPlacement {
  const VictoryOhmiPlacement({
    required this.left,
    required this.top,
    required this.height,
    required this.portrait,
  });

  /// Left and top of Ohmi's box inside the victory, from the stars' top.
  final double left;
  final double top;

  /// Box height (full body) or badge diameter (portrait).
  final double height;
  final bool portrait;

  /// The star row (`SigVictoryStars`: 64 + 80 + 64 dp stars, 2 dp each
  /// side of each star).
  static const double starRowWidth = 220;

  /// Clear space kept from the screen edge and from the ribbon or stars.
  static const double margin = 6;

  /// Visible width of the cheering pose over its height (its opaque box
  /// is 422 × 613 of the 640 px square artwork).
  static const double bodyAspect = 0.66;

  static const double minBody = 80;
  static const double maxBody = 104;
  static const double minPortrait = 36;
  static const double maxPortrait = 60;

  /// How far the portrait badge rises above the panel rim, as a fraction
  /// of its diameter.
  static const double perch = 0.75;

  static VictoryOhmiPlacement? forWidth(double width) {
    final ribbonGap = (width - SigVictory.ribbonWidth) / 2 - 2 * margin;
    final body = math.min(maxBody, ribbonGap / bodyAspect);
    if (body >= minBody) {
      // The square box has transparent sides; the visible body starts
      // [margin] from the edge.
      final side = body * (1 - bodyAspect) / 2;
      return VictoryOhmiPlacement(
        left: margin - side,
        top: body * SigVictoryOhmi.travel,
        height: body,
        portrait: false,
      );
    }
    final starGap = (width - starRowWidth) / 2 - 2 * margin;
    final d = math.min(maxPortrait, starGap);
    if (d < minPortrait) return null;
    return VictoryOhmiPlacement(
      left: margin,
      top: SigVictory.starOverhang - d * perch,
      height: d,
      portrait: true,
    );
  }

  /// The area Ohmi may cover at any point of its animation.
  Rect get envelope => portrait
      ? Rect.fromLTWH(left, top, height, height)
      : Rect.fromLTWH(
          left + height * (1 - bodyAspect) / 2,
          top - height * SigVictoryOhmi.travel,
          height * bodyAspect,
          height * (1 + SigVictoryOhmi.travel),
        );
}

/// The victory's Ohmi, placed in front of the panel by
/// [VictoryOhmiPlacement]. A [Stack] child of [SigVictory].
class SigVictoryOhmiLayer extends StatelessWidget {
  const SigVictoryOhmiLayer({
    required this.prestige,
    this.variant,
    required this.time,
    required this.still,
    required this.arrive,
    super.key,
  });

  final LevelPrestige prestige;
  final VictoryVariant? variant;
  final double time;
  final bool still;
  final double arrive;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: IgnorePointer(
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, box) {
            final place = VictoryOhmiPlacement.forWidth(box.maxWidth);
            if (place == null) return const SizedBox.shrink();
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: place.left,
                  top: place.top,
                  child: SigVictoryOhmi(
                    prestige: prestige,
                    variant: variant,
                    time: time,
                    still: still,
                    arrive: arrive,
                    height: place.height,
                    portrait: place.portrait,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}
