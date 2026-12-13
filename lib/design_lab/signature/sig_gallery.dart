import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/design_lab/signature/sig_booster_art.dart';
import 'package:snap_circuit/design_lab/signature/sig_boosters.dart';
import 'package:snap_circuit/design_lab/signature/sig_device_art.dart';
import 'package:snap_circuit/design_lab/signature/sig_icons.dart';
import 'package:snap_circuit/design_lab/signature/sig_ink.dart';
import 'package:snap_circuit/design_lab/signature/sig_layers.dart';
import 'package:snap_circuit/design_lab/signature/sig_widgets.dart';

/// Large previews of every Concept D device, off and powered, plus the
/// lamp in every documented state. Animated live.
class SigDeviceGallery extends StatelessWidget {
  const SigDeviceGallery({required this.palette, super.key});

  final SignaturePalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Stack(
      children: [
        Positioned.fill(child: SigBackdrop(palette: p)),
        SafeArea(
          child: SigClock(
            builder: (context, t) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                SigHeading(palette: p, text: 'DEVICES · OFF / POWERED'),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.75,
                  children: [
                    for (final d in LabDevice.values)
                      _DeviceCard(palette: p, device: d, time: t),
                  ],
                ),
                const SizedBox(height: 14),
                SigHeading(palette: p, text: 'STATES · BASIC LAMP'),
                const SizedBox(height: 10),
                _States(palette: p, time: t),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.palette,
    required this.device,
    required this.time,
  });

  final SignaturePalette palette;
  final LabDevice device;
  final double time;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final channel = device.index % 4;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(SigRadii.panel),
        border: Border.all(color: p.surfaceEdge),
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              device.label,
              maxLines: 1,
              softWrap: false,
              style: SigType.body.copyWith(
                color: p.text,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final lit in [0.0, 1.0])
                  FittedBox(
                    child: SigDeviceView(
                      palette: p,
                      size: 52,
                      state: SigDeviceState(
                        device: device,
                        channel: channel,
                        lit: device == LabDevice.source ? 1 : lit,
                        time: time,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Every device at a large size, powered and animated, for close review.
class SigDeviceCloseups extends StatelessWidget {
  const SigDeviceCloseups({required this.palette, super.key});

  final SignaturePalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Stack(
      children: [
        Positioned.fill(child: SigBackdrop(palette: p)),
        SafeArea(
          child: SigClock(
            builder: (context, t) => Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Column(
                children: [
                  SigHeading(palette: p, text: 'DEVICES · CLOSE-UP, POWERED'),
                  const SizedBox(height: 8),
                  Expanded(
                    child: GridView.count(
                      crossAxisCount: 3,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: 0.86,
                      children: [
                        for (final d in LabDevice.values)
                          Column(
                            children: [
                              Expanded(
                                child: FittedBox(
                                  child: SigDeviceView(
                                    palette: p,
                                    size: 96,
                                    state: SigDeviceState(
                                      device: d,
                                      channel: d.index % 4,
                                      lit: 1,
                                      time: t,
                                      badge: false,
                                    ),
                                  ),
                                ),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  d.label,
                                  maxLines: 1,
                                  softWrap: false,
                                  style: SigType.label.copyWith(
                                    color: p.text,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _States extends StatelessWidget {
  const _States({required this.palette, required this.time});

  final SignaturePalette palette;
  final double time;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    Widget cell(String label, SigDeviceState s) => Expanded(
      child: Column(
        children: [
          SigDeviceView(palette: p, size: 54, state: s),
          Text(
            label,
            textAlign: TextAlign.center,
            style: SigType.label.copyWith(color: p.textMuted),
          ),
        ],
      ),
    );
    const lamp = LabDevice.lamp;
    return Row(
      children: [
        cell('OFF', SigDeviceState(device: lamp, channel: 1, time: time)),
        cell(
          'POWERED',
          SigDeviceState(device: lamp, channel: 1, lit: 1, time: time),
        ),
        cell(
          'HINT',
          SigDeviceState(device: lamp, channel: 1, time: time, highlight: true),
        ),
        cell(
          'WRONG',
          SigDeviceState(device: lamp, channel: 1, time: time, wrong: true),
        ),
        cell(
          'CELEBRATE',
          SigDeviceState(
            device: lamp,
            channel: 1,
            lit: 1,
            time: time,
            celebrate: true,
          ),
        ),
      ],
    );
  }
}

/// Large previews of the five boosters and every slot state, plus the HUD
/// objects (hearts, coin, stars).
class SigBoosterGallery extends StatelessWidget {
  const SigBoosterGallery({required this.palette, super.key});

  final SignaturePalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Stack(
      children: [
        Positioned.fill(child: SigBackdrop(palette: p)),
        SafeArea(
          child: SigClock(
            builder: (context, t) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                SigHeading(palette: p, text: 'BOOSTER TOOLS'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final b in LabBooster.values)
                      Expanded(
                        child: SigArt(
                          size: 64,
                          semantics: b.label,
                          draw: (c) => SigBoosterArt.paint(c, p, b, time: t),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                SigHeading(palette: p, text: 'SLOT STATES'),
                const SizedBox(height: 14),
                _SlotStates(palette: p, time: t),
                const SizedBox(height: 16),
                SigHeading(palette: p, text: 'HUD OBJECTS'),
                const SizedBox(height: 12),
                _HudObjects(palette: p, time: t),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SlotStates extends StatelessWidget {
  const _SlotStates({required this.palette, required this.time});

  final SignaturePalette palette;
  final double time;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    const rows = [
      (LabBooster.hammer, SigToolState.available, 'AVAILABLE'),
      (LabBooster.hint, SigToolState.selected, 'SELECTED'),
      (LabBooster.freeTurn, SigToolState.pressed, 'PRESSED'),
      (LabBooster.undo, SigToolState.activating, 'ACTIVATING'),
      (LabBooster.shuffle, SigToolState.empty, 'BUY · COINS'),
      (LabBooster.hammer, SigToolState.unavailable, 'LOCKED'),
    ];
    return Wrap(
      spacing: 10,
      runSpacing: 16,
      children: [
        for (final (b, s, label) in rows)
          SizedBox(
            width: 104,
            child: Column(
              children: [
                SizedBox(
                  width: 78,
                  child: SigToolSlot(
                    palette: p,
                    tool: SigTool(b, state: s, count: 2),
                    time: time,
                  ),
                ),
                const SizedBox(height: 2),
                Text(label, style: SigType.label.copyWith(color: p.textMuted)),
              ],
            ),
          ),
      ],
    );
  }
}

class _HudObjects extends StatelessWidget {
  const _HudObjects({required this.palette, required this.time});

  final SignaturePalette palette;
  final double time;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final crack = (time * 0.6) % 1;
    Widget item(String label, void Function(Canvas c) draw) => Expanded(
      child: Column(
        children: [
          SigArt(size: 52, draw: draw),
          const SizedBox(height: 4),
          Text(label, style: SigType.label.copyWith(color: p.textMuted)),
        ],
      ),
    );
    return Row(
      children: [
        item('HEART', (c) => SigIcons.heart(c, p)),
        item('LOSING', (c) => SigIcons.heart(c, p, crack: crack)),
        item('SPENT', (c) => SigIcons.heart(c, p, empty: true)),
        item('COIN', (c) => SigIcons.coin(c, p, spin: (time * 0.5) % 1)),
        item('STAR', (c) => SigIcons.star(c, p)),
        item('NO STAR', (c) => SigIcons.star(c, p, fill: 0)),
      ],
    );
  }
}
