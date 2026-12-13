import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/progression/sig_map_sector.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// Level map preview (Phase 5.4): the whole 100-level campaign as one
/// power network. Ten sectors, each a run of level nodes on an energised
/// trace that ends in a device milestone. Level 1 is at the bottom; the
/// map opens on the current sector and scrolls lazily (one list item per
/// sector). Everything comes from the player's real [progress]; only
/// unlocked levels open through [onLevel].
class SigLevelMap extends StatefulWidget {
  const SigLevelMap({
    required this.palette,
    required this.progress,
    this.onLevel,
    this.onBack,
    super.key,
  });

  final SignaturePalette palette;
  final ProgressView progress;
  final ValueChanged<int>? onLevel;
  final VoidCallback? onBack;

  @override
  State<SigLevelMap> createState() => _SigLevelMapState();
}

class _SigLevelMapState extends State<SigLevelMap> {
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: SigMapSector.offsetOf(widget.progress.current),
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return Stack(
      children: [
        Positioned.fill(child: SigBackdrop(palette: p)),
        SafeArea(
          child: Column(
            children: [
              _Header(
                palette: p,
                progress: widget.progress,
                onBack: widget.onBack,
              ),
              Expanded(
                child: SigClock(
                  builder: (context, t) => ListView.builder(
                    controller: _scroll,
                    reverse: true,
                    itemCount: widget.progress.sectors,
                    itemExtent: SigMapSector.height,
                    itemBuilder: (context, i) => SigMapSector(
                      palette: p,
                      sector: i,
                      progress: widget.progress,
                      onLevel: widget.onLevel,
                      time: t,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.palette, required this.progress, this.onBack});

  final SignaturePalette palette;
  final ProgressView progress;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final sector = CampaignSectors.sectorOf(progress.current);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Row(
        children: [
          if (onBack case final back?) ...[
            SigBackButton(palette: p, onTap: back),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'POWER NETWORK',
                  style: SigType.headline.copyWith(color: p.text),
                ),
                Text(
                  'NOW IN SECTOR ${sector + 1} · '
                  '${CampaignSectors.nameOf(sector).toUpperCase()}',
                  style: SigType.label.copyWith(color: p.textMuted),
                ),
              ],
            ),
          ),
          Semantics(
            label: '${progress.totalStars} stars earned',
            excludeSemantics: true,
            child: Row(
              children: [
                SigArt(size: 26, draw: (c) => SigIcons.star(c, p)),
                const SizedBox(width: 6),
                Text(
                  '${progress.totalStars}',
                  style: SigType.counter.copyWith(color: p.text),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
