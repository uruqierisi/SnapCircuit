import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/progression/sig_device_detail.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/progression/device_unlocks.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// The Device Collection Album (GDD §13; Phase 17, D-072): the original
/// series and the twenty-world expansion series. A device is collected
/// once the player completes the level that unlocks it (derived from
/// saved progress); collected devices run their powered animation and
/// show NEW until their card is opened, the others show a dark
/// silhouette and their unlock level.
class SigCollection extends StatelessWidget {
  const SigCollection({
    required this.palette,
    required this.progress,
    this.onBack,
    this.badge,
    this.onBadge,
    this.isNew = const {},
    this.onOpen,
    super.key,
  });

  final SignaturePalette palette;
  final ProgressView progress;
  final VoidCallback? onBack;

  /// The profile badge, and how to change it (null: no badge action).
  final DeviceModel? badge;
  final ValueChanged<DeviceModel>? onBadge;

  /// Collected devices not opened yet (NEW markers).
  final Set<DeviceModel> isNew;

  /// A device card was opened (clears its NEW marker).
  final ValueChanged<DeviceModel>? onOpen;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final devices = DeviceModel.collectable
        .where((d) => DeviceUnlocks.levelOf(d, levels: progress.levels) != null)
        .toList();
    final series = [
      ('ORIGINAL SERIES', DeviceModel.original),
      ('WORLD SERIES', DeviceModel.expansion),
    ];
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
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  sliver: SliverToBoxAdapter(
                    child: _Meter(
                      palette: p,
                      have: progress.revealedDevices,
                      of: devices.length,
                    ),
                  ),
                ),
                for (final (title, members) in series)
                  if (members.where(devices.contains).toList() case final shown
                      when shown.isNotEmpty) ...[
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      sliver: SliverToBoxAdapter(
                        child: SigHeading(
                          palette: p,
                          text:
                              '$title · ${shown.where(progress.isRevealed).length}'
                              '/${shown.length}',
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                      sliver: SliverGrid.count(
                        crossAxisCount: 2,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.08,
                        children: [
                          for (final d in shown)
                            _Card(
                              palette: p,
                              device: d,
                              open: progress.isRevealed(d),
                              fresh: isNew.contains(d),
                              milestone: DeviceUnlocks.levelOf(
                                d,
                                levels: progress.levels,
                              ),
                              time: t,
                              isBadge: d == badge,
                              onOpen: onOpen,
                              onBadge: switch (onBadge) {
                                final choose? => () => choose(d),
                                null => null,
                              },
                            ),
                        ],
                      ),
                    ),
                  ],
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
    required this.fresh,
    required this.milestone,
    required this.time,
    required this.isBadge,
    required this.onOpen,
    required this.onBadge,
  });

  final SignaturePalette palette;
  final DeviceModel device;
  final bool open;

  /// Collected and not opened yet: shows NEW.
  final bool fresh;
  final ValueChanged<DeviceModel>? onOpen;
  final int? milestone;
  final double time;
  final bool isBadge;
  final VoidCallback? onBadge;

  void _detail(BuildContext context) {
    if (open) onOpen?.call(device);
    _push(context);
  }

  void _push(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SigDeviceDetail(
        palette: palette,
        device: device,
        milestone: milestone,
        open: open,
        isBadge: isBadge,
        onBadge: onBadge,
        onBack: () => Navigator.of(context).maybePop(),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final world = device.world;
    final status = open
        ? (world == null ? 'UNLOCKED' : 'WORLD ${world + 1}')
        : milestone == null
        ? 'LOCKED'
        : 'UNLOCKS AT LV $milestone';
    return Semantics(
      container: true,
      button: true,
      label:
          '${device.label}, ${open ? 'unlocked' : status.toLowerCase()}'
          '${fresh ? ', new' : ''}',
      onTap: () => _detail(context),
      excludeSemantics: true,
      child: SigPressable(
        onTap: () => _detail(context),
        child: Stack(
          children: [
            Positioned.fill(child: _body(p, status)),
            if (fresh)
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(SigRadii.chip),
                  ),
                  child: Text(
                    'NEW',
                    style: SigType.label.copyWith(
                      color: p.onAccent,
                      fontSize: 10,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _body(SignaturePalette p, String status) => Container(
    padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
    decoration: BoxDecoration(
      color: p.surface,
      borderRadius: BorderRadius.circular(SigRadii.panel),
      border: Border.all(
        color: open ? p.surfaceEdge : p.surfaceHigh,
        width: 1.5,
      ),
      boxShadow: [
        BoxShadow(color: p.shadow, blurRadius: 6, offset: const Offset(0, 3)),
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
          style: SigType.label.copyWith(color: open ? p.text : p.textMuted),
        ),
      ],
    ),
  );
}

/// Collection progress, and a quiet celebration once all are collected.
class _Meter extends StatelessWidget {
  const _Meter({required this.palette, required this.have, required this.of});

  final SignaturePalette palette;
  final int have;
  final int of;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final done = have >= of;
    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(SigRadii.chip),
            child: LinearProgressIndicator(
              value: of == 0 ? 0 : have / of,
              minHeight: 8,
              color: done ? p.success : p.accent,
              backgroundColor: p.surfaceHigh,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            done
                ? 'COLLECTION COMPLETE · EVERY DEVICE IS POWERED'
                : 'NEW DEVICES ARRIVE AS YOU ADVANCE THROUGH EVERY WORLD',
            style: SigType.label.copyWith(color: done ? p.text : p.textMuted),
          ),
        ],
      ),
    );
  }
}
