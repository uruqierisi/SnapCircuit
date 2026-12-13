import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/design_lab/signature/sig_device_art.dart';
import 'package:snap_circuit/design_lab/signature/sig_device_detail.dart';
import 'package:snap_circuit/design_lab/signature/sig_layers.dart';
import 'package:snap_circuit/design_lab/signature/sig_progress_preview.dart';
import 'package:snap_circuit/design_lab/signature/sig_widgets.dart';

/// Device collection preview (GDD §13): ten devices; unlocked ones run
/// their powered animation, locked ones show a dark silhouette and their
/// milestone (milestone numbers are placeholders until the owner sets
/// them).
class SigCollection extends StatelessWidget {
  const SigCollection({
    required this.palette,
    this.unlocked = SigProgressPreview.unlockedDevices,
    super.key,
  });

  final SignaturePalette palette;
  final int unlocked;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final devices = LabDevice.values
        .where((d) => d != LabDevice.source)
        .toList();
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
                        Text(
                          'DEVICES',
                          style: SigType.headline.copyWith(color: p.text),
                        ),
                        const Spacer(),
                        Text(
                          '$unlocked / ${devices.length}',
                          style: SigType.counter.copyWith(color: p.text),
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
                      for (final (i, d) in devices.indexed)
                        _Card(
                          palette: p,
                          device: d,
                          open: i < unlocked,
                          milestone: i + 1,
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
  final LabDevice device;
  final bool open;
  final int milestone;
  final double time;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return GestureDetector(
      onTap: open
          ? () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SigDeviceDetail(palette: p, device: device),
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
              open ? 'UNLOCKED' : 'UNLOCKS AT LV ${milestone * 10}',
              style: SigType.label.copyWith(color: open ? p.text : p.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
