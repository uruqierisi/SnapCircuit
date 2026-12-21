import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/game/progression/world_power.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// Campaign progress on the menu: current sector, its ten-level charge
/// bar and the stars earned, from the player's real progress.
class SigMenuProgress extends StatelessWidget {
  const SigMenuProgress({
    required this.palette,
    required this.progress,
    super.key,
  });

  final SignaturePalette palette;
  final ProgressView progress;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final current = progress.current;
    final sector = CampaignSectors.sectorOf(current);
    final first = sector * CampaignSectors.size + 1;
    const size = CampaignSectors.size;
    return Semantics(
      label:
          'Checkpoint ${CampaignSectors.checkpointOf(current)}, '
          '${progress.sectorCompleted(sector)} of '
          '$size levels complete, ${progress.totalStars} stars',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                // One line at every width and text size: the full
                // World · Sector · Checkpoint place shrinks, never wraps.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    CampaignSectors.placeOf(progress.current),
                    maxLines: 1,
                    style: SigType.label.copyWith(color: p.textMuted),
                  ),
                ),
              ),
              SigArt(size: 18, draw: (c) => SigIcons.star(c, p)),
              const SizedBox(width: 4),
              Text(
                '${progress.totalStars}',
                style: SigType.label.copyWith(color: p.text),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < size; i++) ...[
                Expanded(
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: progress.isCompleted(first + i)
                          ? p.energyBodyOf(0)
                          : first + i == current
                          ? p.accent.withValues(alpha: 0.35)
                          : p.surfaceEdge,
                      borderRadius: BorderRadius.circular(SigRadii.chip / 2),
                    ),
                  ),
                ),
                if (i < size - 1) const SizedBox(width: 3),
              ],
            ],
          ),
          const SizedBox(height: 6),
          // What the island shows, and the next visible change (Phase 18F).
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              WorldPower.of(progress.completedIn, current).status,
              maxLines: 1,
              style: SigType.label.copyWith(color: p.accent),
            ),
          ),
        ],
      ),
    );
  }
}
