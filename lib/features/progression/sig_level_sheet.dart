import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// What the level preview shows, all from real level data and progress.
/// [attempt] is the level of a saved unfinished attempt, if any.
typedef SigLevelFacts = ({
  int level,
  int bestStars,
  int moveBudget,
  int threeStarMoves,
  int rows,
  int cols,
  int? attempt,
});

/// The level preview opened from the map (Phase 7): level and sector,
/// best stars, the move budget and the three-star target, the board
/// size, the device a milestone powers, and one action. With another
/// level's attempt saved, the action continues that attempt instead
/// (the engine keeps one attempt at a time) and says so.
class SigLevelSheet extends StatelessWidget {
  const SigLevelSheet({
    required this.palette,
    required this.facts,
    required this.onPlay,
    super.key,
  });

  final SignaturePalette palette;
  final SigLevelFacts facts;
  final VoidCallback onPlay;

  /// The action label for [facts].
  static String action(SigLevelFacts f) => switch (f.attempt) {
    null => 'PLAY LEVEL ${f.level}',
    final a when a == f.level => 'CONTINUE LEVEL ${f.level}',
    final a => 'CONTINUE LEVEL $a FIRST',
  };

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final f = facts;
    final sector = CampaignSectors.sectorOf(f.level);
    final milestone = CampaignSectors.isMilestone(f.level);
    final other = f.attempt != null && f.attempt != f.level;
    return Container(
      padding: EdgeInsets.fromLTRB(
        22,
        14,
        22,
        18 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(SigRadii.sheet),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: p.surfaceEdge,
                borderRadius: BorderRadius.circular(SigRadii.chip),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'SECTOR ${sector + 1} · '
            '${CampaignSectors.nameOf(sector).toUpperCase()}',
            textAlign: TextAlign.center,
            style: SigType.label.copyWith(color: p.textMuted),
          ),
          Text(
            'LEVEL ${f.level}',
            textAlign: TextAlign.center,
            style: SigType.headline.copyWith(color: p.text, fontSize: 34),
          ),
          const SizedBox(height: 8),
          Semantics(
            label: f.bestStars == 0
                ? 'Not completed yet'
                : 'Best ${f.bestStars} of 3 stars',
            excludeSemantics: true,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 3; i++)
                  Opacity(
                    opacity: i < f.bestStars ? 1 : 0.22,
                    child: SigArt(size: 34, draw: (c) => SigIcons.star(c, p)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _Fact(palette: p, label: 'MOVES', value: '${f.moveBudget}'),
              _Fact(
                palette: p,
                label: '3 STARS',
                value: '≤ ${f.threeStarMoves}',
              ),
              _Fact(palette: p, label: 'BOARD', value: '${f.cols}×${f.rows}'),
            ],
          ),
          if (milestone) ...[
            const SizedBox(height: 12),
            _Milestone(
              palette: p,
              device: CampaignSectors.milestoneDevice(sector),
            ),
          ],
          if (other) ...[
            const SizedBox(height: 12),
            Text(
              'LEVEL ${f.attempt} IS IN PROGRESS · FINISH IT FIRST',
              textAlign: TextAlign.center,
              style: SigType.label.copyWith(color: p.warning),
            ),
          ],
          const SizedBox(height: 16),
          SigButton(
            palette: p,
            label: action(f),
            onPressed: onPlay,
            height: 60,
            colour: p.success,
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({
    required this.palette,
    required this.label,
    required this.value,
  });

  final SignaturePalette palette;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      label: '$label $value',
      excludeSemantics: true,
      child: Column(
        children: [
          Text(
            value,
            style: SigType.counter.copyWith(color: palette.text, fontSize: 22),
          ),
          Text(label, style: SigType.label.copyWith(color: palette.textMuted)),
        ],
      ),
    ),
  );
}

class _Milestone extends StatelessWidget {
  const _Milestone({required this.palette, required this.device});

  final SignaturePalette palette;
  final DeviceModel device;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Milestone: powers the ${device.label}',
    excludeSemantics: true,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SigDeviceView(
          palette: palette,
          size: 30,
          state: SigDeviceState(
            device: device,
            channel: 1,
            lit: 1,
            badge: false,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'MILESTONE · POWERS THE ${device.label.toUpperCase()}',
          style: SigType.label.copyWith(color: palette.text),
        ),
      ],
    ),
  );
}
