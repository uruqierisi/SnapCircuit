import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/design_lab/signature/sig_device_art.dart';
import 'package:snap_circuit/design_lab/signature/sig_layers.dart';
import 'package:snap_circuit/design_lab/signature/sig_progress_preview.dart';
import 'package:snap_circuit/design_lab/signature/sig_widgets.dart';

/// Collection detail (Phase 5.4): one device large, powered and animated,
/// with what it does, its three board states and where it unlocks.
class SigDeviceDetail extends StatelessWidget {
  const SigDeviceDetail({
    required this.palette,
    required this.device,
    super.key,
  });

  final SignaturePalette palette;
  final LabDevice device;

  /// Original flavour text (placeholder copy until the owner writes it).
  static String describe(LabDevice d) => switch (d) {
    LabDevice.source => 'Where every circuit begins. Always live.',
    LabDevice.lamp => 'A warm bulb that flickers to life on power.',
    LabDevice.robot => 'A pocket helper. Power wakes it and opens its eyes.',
    LabDevice.fan => 'Spins up smoothly and coasts to a stop when cut off.',
    LabDevice.battery => 'Fills bar by bar while the current flows.',
    LabDevice.neonLamp => 'A bent glass tube that strikes with a flicker.',
    LabDevice.industrialFan => 'Heavy blades behind a guard. Slow to start.',
    LabDevice.powerCell => 'A crystal core that pulses with stored energy.',
    LabDevice.advancedRobot => 'Its visor scanner sweeps once it boots.',
    LabDevice.generator => 'Copper coils glow and arcs jump the posts.',
    LabDevice.circuitCore => 'Nine cores light in a travelling wave.',
  };

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final index = SigProgressPreview.devices.indexOf(device);
    return Stack(
      children: [
        Positioned.fill(child: SigBackdrop(palette: p)),
        SafeArea(
          child: SigClock(
            builder: (context, t) => ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Text(
                  device.label.toUpperCase(),
                  style: SigType.headline.copyWith(color: p.text),
                ),
                Text(
                  index < 0
                      ? 'ON EVERY BOARD'
                      : 'MILESTONE · LEVEL ${(index + 1) * 10}',
                  style: SigType.label.copyWith(color: p.textMuted),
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
