import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';

/// Lists the worlds (lazily) with their completion; open worlds show their
/// five sectors. Choosing an open sector calls [onZone].
Future<void> showWorldPicker(
  BuildContext context, {
  required SignaturePalette palette,
  required ProgressView progress,
  required int zone,
  required ValueChanged<int> onZone,
}) {
  final p = palette;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.backgroundTop,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(SigRadii.sheet)),
    ),
    builder: (sheet) => FractionallySizedBox(
      heightFactor: 0.82,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'WORLDS',
                      style: SigType.headline.copyWith(color: p.text),
                    ),
                  ),
                  Text(
                    '${progress.completedLevels} / ${progress.levels} LEVELS',
                    style: SigType.label.copyWith(color: p.textMuted),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _WorldList(
                palette: p,
                progress: progress,
                shown: zone,
                onZone: (z) {
                  Navigator.of(sheet).pop();
                  onZone(z);
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The world cards, opened near the shown world; owns its controller.
class _WorldList extends StatefulWidget {
  const _WorldList({
    required this.palette,
    required this.progress,
    required this.shown,
    required this.onZone,
  });

  final SignaturePalette palette;
  final ProgressView progress;
  final int shown;
  final ValueChanged<int> onZone;

  @override
  State<_WorldList> createState() => _WorldListState();
}

class _WorldListState extends State<_WorldList> {
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset:
        widget.shown ~/ CampaignStructure.sectorsPerWorld * _WorldCard.estimate,
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView.builder(
    controller: _scroll,
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
    itemCount: widget.progress.worlds,
    itemBuilder: (_, w) => _WorldCard(
      palette: widget.palette,
      progress: widget.progress,
      world: w,
      shown: widget.shown,
      onZone: widget.onZone,
    ),
  );
}

class _WorldCard extends StatelessWidget {
  const _WorldCard({
    required this.palette,
    required this.progress,
    required this.world,
    required this.shown,
    required this.onZone,
  });

  /// Rough card height, to open the list near the shown world.
  static const double estimate = 196;

  final SignaturePalette palette;
  final ProgressView progress;
  final int world;
  final int shown;
  final ValueChanged<int> onZone;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final firstZone = world * CampaignStructure.sectorsPerWorld;
    final open = progress.isZoneOpen(firstZone);
    final percent = (progress.worldCompletion(world) * 100).floor();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(SigRadii.panel),
          border: Border.all(
            color: shown ~/ CampaignStructure.sectorsPerWorld == world
                ? p.accent
                : p.surfaceEdge,
            width: 2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _WorldIsland(palette: p, world: world, open: open, size: 84),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'WORLD ${world + 1}',
                        style: SigType.label.copyWith(color: p.textMuted),
                      ),
                      Text(
                        CampaignStructure.worldName(world).toUpperCase(),
                        style: SigType.title.copyWith(
                          color: open ? p.text : p.textMuted,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                SigRadii.chip,
                              ),
                              child: LinearProgressIndicator(
                                value: progress.worldCompletion(world),
                                minHeight: 8,
                                backgroundColor: p.slot,
                                color: p.success,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (open)
                            Text(
                              '$percent%',
                              style: SigType.label.copyWith(color: p.text),
                            )
                          else
                            Icon(Icons.lock, size: 18, color: p.textMuted),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var s = 0; s < CampaignStructure.sectorsPerWorld; s++)
                  if (firstZone + s < progress.zones)
                    _SectorChip(
                      palette: p,
                      label: 'SECTOR ${s + 1}',
                      percent: (progress.zoneCompletion(firstZone + s) * 100)
                          .floor(),
                      open: progress.isZoneOpen(firstZone + s),
                      selected: firstZone + s == shown,
                      onTap: () => onZone(firstZone + s),
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A world's floating island (Phase 18.7): in colour once open; a dimmed
/// preview with a lock before that.
class _WorldIsland extends StatelessWidget {
  const _WorldIsland({
    required this.palette,
    required this.world,
    required this.open,
    required this.size,
  });

  final SignaturePalette palette;
  final int world;
  final bool open;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final art = Image.asset(
      ArtAssets.world(world),
      width: size,
      height: size,
      cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
    );
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: open
            ? art
            : Stack(
                alignment: Alignment.center,
                children: [
                  ColorFiltered(
                    colorFilter: const ColorFilter.matrix(ArtTones.unpowered),
                    child: Opacity(opacity: 0.75, child: art),
                  ),
                  Container(
                    width: size * 0.4,
                    height: size * 0.4,
                    decoration: BoxDecoration(
                      color: p.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: p.surfaceEdge, width: 2),
                      boxShadow: [BoxShadow(color: p.shadow, blurRadius: 8)],
                    ),
                    child: Icon(Icons.lock, size: size * 0.2, color: p.text),
                  ),
                ],
              ),
      ),
    );
  }
}

class _SectorChip extends StatelessWidget {
  const _SectorChip({
    required this.palette,
    required this.label,
    required this.percent,
    required this.open,
    required this.selected,
    required this.onTap,
  });

  final SignaturePalette palette;
  final String label;
  final int percent;
  final bool open;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final body = Container(
      constraints: const BoxConstraints(minHeight: 44, minWidth: 96),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: selected ? p.accent : (open ? p.surfaceHigh : p.slot),
        borderRadius: BorderRadius.circular(SigRadii.chip),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: SigType.label.copyWith(
              color: selected ? p.onAccent : (open ? p.text : p.textMuted),
            ),
          ),
          Text(
            open ? '$percent%' : 'LOCKED',
            style: SigType.label.copyWith(
              color: selected ? p.onAccent : p.textMuted,
            ),
          ),
        ],
      ),
    );
    return Semantics(
      container: true,
      button: open,
      enabled: open,
      label: open ? '$label, $percent percent complete' : '$label, locked',
      onTap: open ? onTap : null,
      excludeSemantics: true,
      child: open ? SigPressable(onTap: onTap, child: body) : body,
    );
  }
}
