import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// The milestone closing a sector: the device it unlocks on a dark
/// substation pad, powered once the sector is complete.
class SigMapMilestone extends StatelessWidget {
  const SigMapMilestone({
    required this.palette,
    required this.sector,
    required this.level,
    required this.progress,
    required this.onLevel,
    required this.time,
    this.onLocked,
    super.key,
  });

  final SignaturePalette palette;
  final int sector;
  final int level;
  final ProgressView progress;
  final ValueChanged<int>? onLevel;
  final ValueChanged<int>? onLocked;
  final double time;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final device = CampaignSectors.milestoneDevice(sector);
    final open = progress.isCompleted(level);
    final here = !open && level == progress.current;
    final call = progress.isUnlocked(level) ? onLevel : onLocked;
    final tap = call == null ? null : () => call(level);
    return Semantics(
      container: true,
      button: tap != null,
      label:
          'Level $level milestone, ${device.label}, '
          '${open ? 'completed' : (here ? 'play' : 'locked')}',
      onTap: tap,
      excludeSemantics: true,
      child: SigPressable(
        onTap: tap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Expanded(child: SizedBox()),
            Container(
              width: 108,
              height: 108,
              decoration: BoxDecoration(
                color: p.tray,
                borderRadius: BorderRadius.circular(SigRadii.panel),
                border: Border.all(
                  color: open || here ? p.energyOf(0) : p.trayRim,
                  width: 3,
                ),
              ),
              child: Opacity(
                opacity: open || here ? 1 : 0.55,
                child: SigDeviceView(
                  palette: p,
                  size: 64,
                  state: SigDeviceState(
                    device: device,
                    channel: 0,
                    lit: open ? 1 : 0,
                    time: time,
                    badge: false,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Text(
                  'LV $level\n${device.label.toUpperCase()}',
                  style: SigType.label.copyWith(
                    color: open ? p.text : p.textMuted,
                    height: 1.3,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
