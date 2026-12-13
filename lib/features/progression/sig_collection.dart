import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/progression/sig_device_detail.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// Device collection (GDD §13): ten devices. A device is revealed once
/// the player completes the milestone level that features it (derived
/// from saved progress, D-055); revealed devices run their powered
/// animation, the others show a dark silhouette and their milestone.
class SigCollection extends StatelessWidget {
  const SigCollection({
    required this.palette,
    required this.progress,
    this.onBack,
    super.key,
  });

  final SignaturePalette palette;
  final ProgressView progress;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final devices = DeviceModel.collectable;
    return Stack(
      children: [
        Positioned.fill(child: SigBackdrop(palette: p)),
        SafeArea(
          child: SigClock(
            builder: (context, t) => CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        if (onBack case final back?) ...[
                          SigBackButton(palette: p, onTap: back),
                          const SizedBox(width: 10),
                        ],
                        Text(
                          'DEVICES',
                          style: SigType.headline.copyWith(color: p.text),
                        ),
                        const Spacer(),
                        Semantics(
                          label:
                              '${progress.revealedDevices} of '
                              '${devices.length} devices unlocked',
                          excludeSemantics: true,
                          child: Text(
                            '${progress.revealedDevices} / ${devices.length}',
                            style: SigType.counter.copyWith(color: p.text),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                  sliver: SliverGrid.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.08,
                    children: [
                      for (final d in devices)
                        _Card(
                          palette: p,
                          device: d,
                          open: progress.isRevealed(d),
                          milestone: CampaignSectors.milestoneOf(
                            d,
                            levels: progress.levels,
                          ),
                          time: t,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.palette,
    required this.device,
    required this.open,
    required this.milestone,
    required this.time,
  });

  final SignaturePalette palette;
  final DeviceModel device;
  final bool open;
  final int? milestone;
  final double time;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final status = open
        ? 'UNLOCKED'
        : milestone == null
        ? 'LOCKED'
        : 'UNLOCKS AT LV $milestone';
    return Semantics(
      container: true,
      button: open,
      label: '${device.label}, ${status.toLowerCase()}',
      onTap: open
          ? () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SigDeviceDetail(
                  palette: p,
                  device: device,
                  milestone: milestone,
                  onBack: () => Navigator.of(context).maybePop(),
                ),
              ),
            )
          : null,
      excludeSemantics: true,
      child: SigPressable(
        onTap: open
            ? () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SigDeviceDetail(
                    palette: p,
                    device: device,
                    milestone: milestone,
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                ),
              )
            : null,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(SigRadii.panel),
            border: Border.all(
              color: open ? p.surfaceEdge : p.surfaceHigh,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: p.shadow,
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            children: [
              Expanded(
                child: Opacity(
                  opacity: open ? 1 : 0.35,
                  child: FittedBox(
                    child: SigDeviceView(
                      palette: p,
                      size: 70,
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
              ),
              Text(
                device.label,
                textAlign: TextAlign.center,
                style: SigType.body.copyWith(
                  color: p.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                status,
                style: SigType.label.copyWith(
                  color: open ? p.text : p.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
