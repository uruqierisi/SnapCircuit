import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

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

/// A secondary destination: a calm surface tile with its own icon, so
/// the single green Play stays the only loud action.
class SigDestination extends StatelessWidget {
  const SigDestination({
    required this.palette,
    required this.label,
    required this.icon,
    required this.onTap,
    super.key,
  });

  final SignaturePalette palette;
  final String label;
  final Widget icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Semantics(
      container: true,
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: SigPressable(
        onTap: onTap,
        child: Container(
          height: 74,
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(SigRadii.tool),
            boxShadow: [
              BoxShadow(
                color: p.shadow,
                offset: const Offset(0, 3),
                blurRadius: 6,
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox.square(dimension: 40, child: Center(child: icon)),
              const SizedBox(height: 4),
              Text(label, style: SigType.label.copyWith(color: p.text)),
            ],
          ),
        ),
      ),
    );
  }

  /// Map: three level nodes on an energised trace.
  static Widget mapIcon(SignaturePalette p) => SigArt(
    size: 36,
    draw: (c) {
      const pts = [Offset(-0.7, 0.6), Offset(0, -0.1), Offset(0.7, -0.6)];
      c
        ..drawLine(pts[0], pts[1], SigInk(c, p).line(p.energyOf(0), 0.2))
        ..drawLine(pts[1], pts[2], SigInk(c, p).line(p.lockedInlay, 0.2));
      for (final (i, o) in pts.indexed) {
        SigInk(c, p).solid(
          SigInk.rr(o.dx - 0.26, o.dy - 0.26, 0.52, 0.52, 0.12),
          i < 2 ? p.energyBodyOf(0) : p.lockedBody,
          outline: 0.06,
        );
      }
    },
  );

  /// Devices: the lamp, lit.
  static Widget devicesIcon(SignaturePalette p) => SigDeviceView(
    palette: p,
    size: 34,
    state: const SigDeviceState(
      device: DeviceModel.lamp,
      channel: 1,
      lit: 1,
      badge: false,
    ),
  );
}
