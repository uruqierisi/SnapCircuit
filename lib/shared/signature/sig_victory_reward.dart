import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/victory_tones.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/shared/signature/sig_victory_header.dart';
import 'package:snap_circuit/shared/signature/sig_victory_style.dart';

/// The coin reward of a win (Phase 18.11): the illustrated coin pile on
/// a glowing pedestal of the prestige colour, and the amount counting up
/// in large type while the coins fly to the balance. [amount] is the real
/// settled reward; [k] is the 0…1 count-up.
class SigVictoryReward extends StatelessWidget {
  const SigVictoryReward({
    required this.palette,
    required this.tone,
    required this.amount,
    required this.k,
    super.key,
  });

  final SignaturePalette palette;
  final VictoryTone tone;
  final int amount;
  final double k;

  /// Decoded width of the coin pile (about 50 dp on a 2.6× screen).
  static const int decode = 160;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final on = k > 0;
    final pop = on ? 1 + 0.12 * (1 - k) : 0.85;
    return Semantics(
      label: 'Reward, $amount coins',
      excludeSemantics: true,
      child: Opacity(
        opacity: on ? 1 : 0.35,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 50,
              height: 50,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  // The pedestal glow under the pile.
                  Container(
                    width: 46,
                    height: 12,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(SigRadii.chip),
                      gradient: RadialGradient(
                        colors: [
                          tone.bright.withValues(alpha: 0.55),
                          tone.bright.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                  Transform.scale(
                    scale: pop,
                    alignment: Alignment.bottomCenter,
                    child: Image(
                      image: ResizeImage(
                        AssetImage(ArtAssets.reward('coin_pile')),
                        width: decode,
                      ),
                      width: 46,
                      height: 46,
                      filterQuality: FilterQuality.medium,
                      gaplessPlayback: true,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '+${(amount * k).round()}',
              style: SigType.headline.copyWith(
                color: p.text,
                fontSize: 28,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The art the victory panel shows, decoded ahead of time with the board.
abstract final class SigVictoryArt {
  static List<ImageProvider> images(LevelPrestige prestige) => [
    ResizeImage(AssetImage(prestige.ribbonArt), width: SigVictoryRibbon.decode),
    ResizeImage(AssetImage(ArtAssets.reward('star')), width: 256),
    ResizeImage(
      AssetImage(ArtAssets.reward('coin_pile')),
      width: SigVictoryReward.decode,
    ),
  ];
}
