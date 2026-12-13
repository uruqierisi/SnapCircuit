import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/design_lab/signature/sig_icons.dart';
import 'package:snap_circuit/design_lab/signature/sig_ink.dart';
import 'package:snap_circuit/design_lab/signature/sig_layers.dart';
import 'package:snap_circuit/design_lab/signature/sig_map_sector.dart';
import 'package:snap_circuit/design_lab/signature/sig_progress_preview.dart';
import 'package:snap_circuit/design_lab/signature/sig_widgets.dart';

/// Level map preview (Phase 5.4): the whole 100-level campaign as one
/// power network. Ten sectors, each a run of level nodes on an energised
/// trace that ends in a device milestone. Level 1 is at the bottom; the
/// map opens on the current sector and scrolls lazily (one list item per
/// sector). Progress is [SigProgressPreview], never the save.
class SigLevelMap extends StatefulWidget {
  const SigLevelMap({
    required this.palette,
    this.current = SigProgressPreview.current,
    super.key,
  });

  final SignaturePalette palette;
  final int current;

  @override
  State<SigLevelMap> createState() => _SigLevelMapState();
}

class _SigLevelMapState extends State<SigLevelMap> {
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: SigMapSector.offsetOf(widget.current),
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
              _Header(palette: p, current: widget.current),
              Expanded(
                child: SigClock(
                  builder: (context, t) => ListView.builder(
                    controller: _scroll,
                    reverse: true,
                    itemCount: SigProgressPreview.sectors,
                    itemExtent: SigMapSector.height,
                    itemBuilder: (context, i) => SigMapSector(
                      palette: p,
                      sector: i,
                      current: widget.current,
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
  const _Header({required this.palette, required this.current});

  final SignaturePalette palette;
  final int current;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final sector = SigProgressPreview.sectorOf(current);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Row(
        children: [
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
                  '${SigProgressPreview.sectorNames[sector].toUpperCase()}',
                  style: SigType.label.copyWith(color: p.textMuted),
                ),
              ],
            ),
          ),
          Semantics(
            label: '${SigProgressPreview.totalStars} stars earned',
            excludeSemantics: true,
            child: Row(
              children: [
                SigArt(size: 26, draw: (c) => SigIcons.star(c, p)),
                const SizedBox(width: 6),
                Text(
                  '${SigProgressPreview.totalStars}',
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
