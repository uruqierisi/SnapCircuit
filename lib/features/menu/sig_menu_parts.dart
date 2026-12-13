import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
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
          'Sector ${sector + 1}, ${progress.sectorCompleted(sector)} of '
          '$size levels complete, ${progress.totalStars} stars',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'SECTOR ${sector + 1} · '
                  '${CampaignSectors.nameOf(sector).toUpperCase()}',
                  style: SigType.label.copyWith(color: p.textMuted),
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
        ],
      ),
    );
  }
}
