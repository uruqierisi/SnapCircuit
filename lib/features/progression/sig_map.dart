import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/progression/sig_map_sector.dart';
import 'package:snap_circuit/features/progression/sig_map_zones.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// Level map (Phase 5.4, scaled in Phase 16): one 100-level sector of the
/// campaign at a time as a power network of ten checkpoints, each a run
/// of level nodes on an energised trace that ends in a device milestone.
/// The first level is at the bottom; the map opens on the current level
/// and builds lazily (one list item per checkpoint). The zone bar and the
/// WORLDS picker reach other open sectors. Everything comes from the player's real [progress]; only
/// unlocked levels open through [onLevel].
class SigLevelMap extends StatefulWidget {
  const SigLevelMap({
    required this.palette,
    required this.progress,
    this.onLevel,
    this.onLocked,
    this.onBack,
    this.still = false,
    super.key,
  });

  final SignaturePalette palette;
  final ProgressView progress;
  final ValueChanged<int>? onLevel;

  /// A tap on a locked level, so the screen can explain the lock.
  final ValueChanged<int>? onLocked;
  final VoidCallback? onBack;

  /// Reduced motion: the jump back to the current level is instant.
  final bool still;

  @override
  State<SigLevelMap> createState() => _SigLevelMapState();
}

class _SigLevelMapState extends State<SigLevelMap> {
  /// The 100-level sector on screen (Phase 16): the map lists one sector
  /// of ten checkpoints at a time, never the whole campaign.
  late int _zone = widget.progress.currentZone;

  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: _offsetOf(widget.progress.current),
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  int get _zoneFirst => CampaignStructure.firstOfSector(_zone);

  /// Checkpoints (10-level map sectors) in the shown zone.
  int get _checkpoints {
    final left = widget.progress.levels - _zoneFirst + 1;
    const perZone = CampaignStructure.levelsPerSector ~/ CampaignSectors.size;
    final count = (left + CampaignSectors.size - 1) ~/ CampaignSectors.size;
    return count.clamp(1, perZone);
  }

  /// Scroll offset of [level] inside the shown zone.
  double _offsetOf(int level) =>
      SigMapSector.offsetOf(level - CampaignStructure.firstOfSector(_zone) + 1);

  double get _home => _offsetOf(widget.progress.current);

  bool get _homeZone => _zone == widget.progress.currentZone;

  void _showZone(int zone) {
    if (zone == _zone || !widget.progress.isZoneOpen(zone)) return;
    setState(() => _zone = zone);
    final to = zone == widget.progress.currentZone ? _home : 0.0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.jumpTo(to.clamp(0.0, _scroll.position.maxScrollExtent));
      }
    });
  }

  void _jumpHome() {
    if (!_homeZone) {
      _showZone(widget.progress.currentZone);
      return;
    }
    if (!_scroll.hasClients) return;
    final to = _home.clamp(0.0, _scroll.position.maxScrollExtent);
    if (widget.still) {
      _scroll.jumpTo(to);
    } else {
      _scroll.animateTo(
        to,
        duration: SigMotion.scrollTo,
        curve: SigMotion.outCurve,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return Stack(
      children: [
        Positioned.fill(child: SigSkyBackdrop(palette: p)),
        SafeArea(
          child: Column(
            children: [
              _Header(
                palette: p,
                progress: widget.progress,
                onBack: widget.onBack,
              ),
              if (widget.progress.zones > 1)
                SigZoneBar(
                  palette: p,
                  progress: widget.progress,
                  zone: _zone,
                  onZone: _showZone,
                ),
              Expanded(
                child: Stack(
                  children: [
                    SigClock(
                      builder: (context, t) => ListView.builder(
                        controller: _scroll,
                        reverse: true,
                        itemCount: _checkpoints,
                        itemExtent: SigMapSector.height,
                        itemBuilder: (context, i) => SigMapSector(
                          palette: p,
                          sector:
                              _zone *
                                  (CampaignStructure.levelsPerSector ~/
                                      CampaignSectors.size) +
                              i,
                          progress: widget.progress,
                          onLevel: widget.onLevel,
                          onLocked: widget.onLocked,
                          time: t,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 16,
                      child: ListenableBuilder(
                        listenable: _scroll,
                        builder: (context, _) => _JumpHome(
                          palette: p,
                          level: widget.progress.current,
                          visible: !_homeZone || _away(context),
                          up:
                              !_homeZone &&
                                  _zone < widget.progress.currentZone ||
                              _homeZone &&
                                  _scroll.hasClients &&
                                  _scroll.position.hasPixels &&
                                  _scroll.offset < _home,
                          onTap: _jumpHome,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

extension on _SigLevelMapState {
  /// True when the current level is scrolled well out of view.
  bool _away(BuildContext context) {
    if (!_scroll.hasClients) return false;
    final pos = _scroll.position;
    if (!pos.hasViewportDimension || !pos.hasPixels) return false;
    final view = pos.viewportDimension;
    return (_scroll.offset - _home).abs() > view * 0.6;
  }
}

/// "Back to my level": appears once the current level is out of view.
class _JumpHome extends StatelessWidget {
  const _JumpHome({
    required this.palette,
    required this.level,
    required this.visible,
    required this.up,
    required this.onTap,
  });

  final SignaturePalette palette;
  final int level;
  final bool visible;

  /// The current level is above the viewport (the list is reversed).
  final bool up;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: SigMotion.tab,
        child: Center(
          child: Semantics(
            container: true,
            button: true,
            label: 'Back to level $level',
            onTap: visible ? onTap : null,
            excludeSemantics: true,
            child: SigPressable(
              onTap: onTap,
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  color: p.accent,
                  borderRadius: BorderRadius.circular(SigRadii.button),
                  boxShadow: [
                    BoxShadow(
                      color: p.shadow,
                      offset: const Offset(0, 3),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      up ? Icons.arrow_upward : Icons.arrow_downward,
                      color: p.onAccent,
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'LEVEL $level',
                      style: SigType.label.copyWith(color: p.onAccent),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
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
          ExcludeSemantics(
            child: Image.asset(
              ArtAssets.world(CampaignStructure.worldOf(progress.current)),
              width: 58,
              height: 58,
              cacheWidth: (58 * MediaQuery.devicePixelRatioOf(context)).round(),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  CampaignStructure.worldName(
                    CampaignStructure.worldOf(progress.current),
                  ).toUpperCase(),
                  style: SigType.title.copyWith(color: p.text),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  progress.current <= CampaignStructure.levelsPerSector
                      ? 'NOW AT CHECKPOINT ${sector + 1} · '
                            '${CampaignSectors.nameOf(sector).toUpperCase()}'
                      : 'NOW AT LEVEL ${progress.current}',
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
