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
    this.open = true,
    this.isBadge = false,
    this.onBadge,
    super.key,
  });

  final SignaturePalette palette;
  final DeviceModel device;

  /// The milestone level that features [device] (null: not a milestone).
  final int? milestone;
  final VoidCallback? onBack;

  /// False for a device not collected yet: a dark silhouette and how to
  /// earn it, with the board states still shown (Phase 8).
  final bool open;

  /// Whether this device is the profile badge.
  final bool isBadge;

  /// Makes this device the profile badge; null hides the action.
  final VoidCallback? onBadge;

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
    DeviceModel.chargingStation =>
      'Its screen fills bar by bar as the plug drinks.',
    DeviceModel.electricMotor => 'Copper windings warm up and the rotor whirs.',
    DeviceModel.helperDrone => 'Lifts off its skids and hovers, eyes alight.',
    DeviceModel.capacitorBank => 'Three cans charge one after another.',
    DeviceModel.holoSign => 'A hologram flickers up out of thin air.',
    DeviceModel.teslaCoil => 'Arcs crackle from the crown on every pulse.',
    DeviceModel.robotArm => 'Lifts from rest and sways, gripper ready.',
    DeviceModel.solarRover => 'Its deck drinks light while the mast scans.',
    DeviceModel.plasmaGlobe => 'Filaments of light wander inside the glass.',
    DeviceModel.miningDrill => 'The spiral bit bites down into the rock.',
    DeviceModel.quantumComputer =>
      'Qubits blink in patterns nobody can predict.',
    DeviceModel.windTurbine => 'Three long blades wind up to cruising speed.',
    DeviceModel.maglevGyro => 'Floats off its magnets and spins on nothing.',
    DeviceModel.satellite => 'Its solar wings charge one cell at a time.',
    DeviceModel.fusionReactor => 'A loop of plasma races round the ring.',
    DeviceModel.laserEmitter => 'One clean beam, one bright glint.',
    DeviceModel.maintenanceMech => 'Its visor lights and it shifts its weight.',
    DeviceModel.plasmaTurbine => 'The intake glows and roars up to speed.',
    DeviceModel.starShuttle => 'Engines glow on the cradle, ready to fly.',
    DeviceModel.infinityCore => 'Energy loops the frame and never ends.',
  };

  @override
  Widget build(BuildContext context) {
    final p = palette;
    // Pushed as a bare route: without a Material, text shows debug
    // underlines (found in the Phase 8 review, present since Phase 5.4).
    return Material(
      type: MaterialType.transparency,
      child: Stack(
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
                            Text(
                              switch ((open, milestone)) {
                                (false, final int level) =>
                                  'COMPLETE LEVEL $level TO COLLECT',
                                (true, final int level) => switch (device
                                    .world) {
                                  final w? =>
                                    'COLLECTED · WORLD ${w + 1} · LEVEL $level',
                                  null => 'COLLECTED · MILESTONE LEVEL $level',
                                },
                                (_, null) => 'ON EVERY BOARD',
                              },
                              style: SigType.label.copyWith(color: p.textMuted),
                            ),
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
                    child: Opacity(
                      opacity: open ? 1 : 0.35,
                      child: SigDeviceView(
                        palette: p,
                        size: 170,
                        state: SigDeviceState(
                          device: device,
                          channel: 0,
                          lit: open ? 1 : 0,
                          time: t,
                          since: t % 4,
                          badge: false,
                        ),
                      ),
                    ),
                  ),
                  if (onBadge case final choose? when open) ...[
                    const SizedBox(height: 12),
                    _BadgeButton(palette: p, chosen: isBadge, onChoose: choose),
                  ],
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
      ),
    );
  }
}

/// Sets the badge, then reads as chosen (the route above the collection
/// does not rebuild from the save, so it remembers the choice itself).
class _BadgeButton extends StatefulWidget {
  const _BadgeButton({
    required this.palette,
    required this.chosen,
    required this.onChoose,
  });

  final SignaturePalette palette;
  final bool chosen;
  final VoidCallback onChoose;

  @override
  State<_BadgeButton> createState() => _BadgeButtonState();
}

class _BadgeButtonState extends State<_BadgeButton> {
  late bool _chosen = widget.chosen;

  @override
  Widget build(BuildContext context) => SigButton(
    palette: widget.palette,
    label: _chosen ? 'YOUR PROFILE BADGE' : 'USE AS BADGE',
    height: 50,
    onPressed: _chosen
        ? null
        : () {
            widget.onChoose();
            setState(() => _chosen = true);
          },
  );
}
