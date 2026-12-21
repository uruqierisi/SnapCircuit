import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/game/progression/world_power.dart';

/// A milestone win in the Living World (Phase 18F §12.3): what it switched
/// on and the next visible change.
typedef WorldStep = ({WorldMilestone reached, WorldPower power});

/// The world line of a milestone victory: the island lights up (energy
/// leaving the solved circuit), the milestone's title and how many levels
/// remain to the next change. Never shown after ordinary wins.
class SigVictoryWorld extends StatelessWidget {
  const SigVictoryWorld({
    required this.palette,
    required this.step,
    required this.k,
    super.key,
  });

  /// It appears after the coins start flying and before the streak.
  static const double start = 0.66;
  static const double length = 0.12;

  static const double _icon = 30;

  final SignaturePalette palette;
  final WorldStep step;

  /// Appearance progress 0…1.
  final double k;

  /// The accurate next objective, e.g. `5 LEVELS TO DISTRICT ONLINE`.
  static String nextLine(WorldPower power) {
    final next = power.next;
    if (next == null) return 'EVERY SECTOR OF THIS WORLD RESTORED';
    final n = power.toNext;
    return '${n == 1 ? '1 LEVEL' : '$n LEVELS'} TO '
        '${next.title.replaceAll('!', '')}';
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Opacity(
      opacity: k,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: _icon,
            height: _icon,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: ArtTones.energy.withValues(alpha: 0.6 * k),
                  blurRadius: 14 * k,
                ),
              ],
            ),
            child: Image.asset(ArtAssets.island, width: _icon, height: _icon),
          ),
          const SizedBox(width: Space.sm),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    step.reached.title,
                    maxLines: 1,
                    style: SigType.label.copyWith(color: p.accent),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    nextLine(step.power),
                    maxLines: 1,
                    style: SigType.label.copyWith(color: p.textMuted),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
