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
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: SigMapSector.offsetOf(widget.progress.current),
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  double get _home => SigMapSector.offsetOf(widget.progress.current);

  void _jumpHome() {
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
                child: Stack(
                  children: [
                    SigClock(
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
                          visible: _away(context),
                          up:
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
