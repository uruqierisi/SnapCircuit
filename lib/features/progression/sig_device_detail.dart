import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// Collection detail (Phase 5.4): one device large, powered and animated,
/// with what it does, its three board states and where it unlocks.
class SigDeviceDetail extends StatelessWidget {
  const SigDeviceDetail({
    required this.palette,
    required this.device,
    this.milestone,
    this.onBack,
    super.key,
  });

  final SignaturePalette palette;
  final DeviceModel device;

  /// The milestone level that features [device] (null: not a milestone).
  final int? milestone;
  final VoidCallback? onBack;

  /// Original flavour text (placeholder copy until the owner writes it).
  static String describe(DeviceModel d) => switch (d) {
    DeviceModel.source => 'Where every circuit begins. Always live.',
    DeviceModel.lamp => 'A warm bulb that flickers to life on power.',
    DeviceModel.robot => 'A pocket helper. Power wakes it and opens its eyes.',
    DeviceModel.fan => 'Spins up smoothly and coasts to a stop when cut off.',
    DeviceModel.battery => 'Fills bar by bar while the current flows.',
    DeviceModel.neonLamp => 'A bent glass tube that strikes with a flicker.',
    DeviceModel.industrialFan => 'Heavy blades behind a guard. Slow to start.',
    DeviceModel.powerCell => 'A crystal core that pulses with stored energy.',
    DeviceModel.advancedRobot => 'Its visor scanner sweeps once it boots.',
    DeviceModel.generator => 'Copper coils glow and arcs jump the posts.',
    DeviceModel.circuitCore => 'Nine cores light in a travelling wave.',
  };

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Stack(
      children: [
        Positioned.fill(child: SigBackdrop(palette: p)),
        SafeArea(
          child: SigClock(
            builder: (context, t) => ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Row(
                  children: [
                    if (onBack case final back?) ...[
                      SigBackButton(palette: p, onTap: back),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            device.label.toUpperCase(),
                            style: SigType.headline.copyWith(color: p.text),
                          ),
                          Text(switch (milestone) {
                            final int level => 'MILESTONE · LEVEL $level',
                            null => 'ON EVERY BOARD',
                          }, style: SigType.label.copyWith(color: p.textMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  height: 260,
                  decoration: BoxDecoration(
                    color: p.tray,
                    borderRadius: BorderRadius.circular(SigRadii.panel),
                  ),
                  alignment: Alignment.center,
                  child: SigDeviceView(
                    palette: p,
                    size: 170,
                    state: SigDeviceState(
                      device: device,
                      channel: 0,
                      lit: 1,
                      time: t,
                      since: t % 4,
                      badge: false,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  describe(device),
                  style: SigType.body.copyWith(color: p.text, fontSize: 17),
                ),
                const SizedBox(height: 22),
                Text(
                  'ON THE BOARD',
                  style: SigType.label.copyWith(color: p.textMuted),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final (label, lit, wrong) in const [
                      ('OFF', 0.0, false),
                      ('POWERED', 1.0, false),
                      ('FAULT', 0.0, true),
                    ])
                      Expanded(
                        child: Column(
                          children: [
                            SigDeviceView(
                              palette: p,
                              size: 64,
                              state: SigDeviceState(
                                device: device,
                                channel: 0,
                                lit: lit,
                                wrong: wrong,
                                time: t,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              label,
                              style: SigType.label.copyWith(
                                color: wrong ? p.danger : p.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
