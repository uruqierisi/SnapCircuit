import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/game/board/sig_device_ink.dart';
import 'package:snap_circuit/game/board/sig_device_life_ink.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';

/// What a part of a device does when power arrives and leaves (Phase 18F,
/// brief §8). Parts sit on the real anatomy of each illustration.
enum LifePart {
  /// Eyes or a camera lens: they open and light, blink now and then, and
  /// close slowly on shutdown.
  eye,

  /// A filament or glass: warms from amber to white, blooms, then keeps
  /// an afterglow that cools on shutdown.
  bulb,

  /// A gas tube: flickers twice before it holds its light.
  neon,

  /// Blades or a shaft: spin up from rest, run, coast down when cut.
  rotor,

  /// A charge window: indicators fill one by one, flash full, drain.
  meter,

  /// An energy core: a ring bursts out, then it breathes; it collapses
  /// on shutdown.
  core,

  /// Electric arcs jumping off a conductor.
  arc,

  /// A beam that extends from a muzzle and retracts.
  beam,

  /// A status light: a double blink, then a steady slow blink.
  beacon,

  /// A display: a scan line sweeps it, then it shimmers.
  screen,
}

/// One animated part: where (in the illustration's −1…1 box), how large,
/// and when it reacts after the device switches on (seconds).
final class LifeSpot {
  const LifeSpot(
    this.part,
    this.at,
    this.size, {
    this.delay = 0,
    this.count = 5,
    this.angle = 0,
  });

  final LifePart part;
  final Offset at;
  final double size;
  final double delay;

  /// Meter indicators, or rotor blades.
  final int count;

  /// Beam direction (radians, 0 = right, y down).
  final double angle;
}

/// The authored parts of every device illustration (measured on the
/// 384 px art, `build/phase18f/work/devices_grid.png`).
abstract final class SigDeviceLife {
  static const Map<DeviceModel, List<LifeSpot>> spots = {
    DeviceModel.source: [LifeSpot(LifePart.core, Offset(0, 0.12), 0.34)],
    DeviceModel.lamp: [LifeSpot(LifePart.bulb, Offset(0.17, -0.18), 0.27)],
    DeviceModel.neonLamp: [LifeSpot(LifePart.neon, Offset(-0.02, -0.43), 0.38)],
    DeviceModel.robot: [
      LifeSpot(LifePart.eye, Offset(-0.27, -0.37), 0.12),
      LifeSpot(LifePart.eye, Offset(0.08, -0.37), 0.12),
      LifeSpot(LifePart.beacon, Offset(0.62, -0.92), 0.07, delay: 0.25),
      LifeSpot(LifePart.core, Offset(-0.14, 0.11), 0.12, delay: 0.15),
    ],
    DeviceModel.advancedRobot: [
      LifeSpot(LifePart.eye, Offset(-0.03, -0.8), 0.09),
      LifeSpot(LifePart.core, Offset(-0.02, -0.23), 0.13, delay: 0.12),
    ],
    DeviceModel.fan: [
      LifeSpot(LifePart.rotor, Offset(-0.02, -0.34), 0.56, count: 4),
    ],
    DeviceModel.industrialFan: [
      LifeSpot(LifePart.rotor, Offset(0.08, -0.12), 0.62, count: 5),
    ],
    DeviceModel.windTurbine: [
      LifeSpot(LifePart.rotor, Offset(0.04, -0.42), 0.62, count: 3),
    ],
    DeviceModel.generator: [
      LifeSpot(LifePart.rotor, Offset(-0.75, -0.26), 0.22, count: 3),
      LifeSpot(LifePart.core, Offset(-0.29, -0.26), 0.26, delay: 0.2),
    ],
    DeviceModel.electricMotor: [
      LifeSpot(LifePart.rotor, Offset(0.83, 0.02), 0.2, count: 6),
      LifeSpot(LifePart.core, Offset(-0.25, -0.23), 0.22, delay: 0.1),
    ],
    DeviceModel.battery: [
      LifeSpot(LifePart.meter, Offset(0, 0), 0.56, count: 5),
    ],
    DeviceModel.powerCell: [
      LifeSpot(LifePart.meter, Offset(0, -0.03), 0.6, count: 6),
    ],
    DeviceModel.capacitorBank: [
      LifeSpot(LifePart.meter, Offset(-0.67, -0.19), 0.38, count: 3),
      LifeSpot(
        LifePart.meter,
        Offset(-0.08, -0.19),
        0.38,
        count: 3,
        delay: 0.12,
      ),
      LifeSpot(
        LifePart.meter,
        Offset(0.54, -0.19),
        0.38,
        count: 3,
        delay: 0.24,
      ),
    ],
    DeviceModel.chargingStation: [
      LifeSpot(LifePart.screen, Offset(-0.18, -0.55), 0.2),
      LifeSpot(LifePart.beacon, Offset(-0.18, -0.55), 0.06, delay: 0.3),
    ],
    DeviceModel.circuitCore: [LifeSpot(LifePart.core, Offset(0, -0.52), 0.3)],
    DeviceModel.fusionReactor: [
      LifeSpot(LifePart.core, Offset(0, 0.03), 0.4),
      LifeSpot(LifePart.arc, Offset(0, 0.03), 0.3, delay: 0.3),
    ],
    DeviceModel.infinityCore: [
      LifeSpot(LifePart.core, Offset(-0.08, -0.53), 0.36),
      LifeSpot(LifePart.beacon, Offset(-0.02, 0.18), 0.06, delay: 0.2),
    ],
    DeviceModel.quantumComputer: [
      LifeSpot(LifePart.meter, Offset(0, -0.18), 0.62, count: 6),
      LifeSpot(LifePart.screen, Offset(0, -0.18), 0.3, delay: 0.2),
    ],
    DeviceModel.maglevGyro: [
      LifeSpot(LifePart.rotor, Offset(0, -0.33), 0.46, count: 2),
      LifeSpot(LifePart.core, Offset(0, 0.5), 0.3, delay: 0.1),
    ],
    DeviceModel.helperDrone: [
      LifeSpot(LifePart.rotor, Offset(-0.67, -0.34), 0.16, count: 2),
      LifeSpot(LifePart.rotor, Offset(0.71, -0.34), 0.16, count: 2),
      LifeSpot(
        LifePart.rotor,
        Offset(-0.58, 0.37),
        0.16,
        count: 2,
        delay: 0.05,
      ),
      LifeSpot(LifePart.rotor, Offset(0.62, 0.37), 0.16, count: 2, delay: 0.05),
      LifeSpot(LifePart.eye, Offset(0, 0.1), 0.13, delay: 0.2),
    ],
    DeviceModel.holoSign: [LifeSpot(LifePart.screen, Offset(0, -0.59), 0.42)],
    DeviceModel.laserEmitter: [
      LifeSpot(LifePart.beam, Offset(0.33, -0.62), 0.55, angle: -0.6),
      LifeSpot(LifePart.beacon, Offset(-0.48, -0.25), 0.06),
    ],
    DeviceModel.maintenanceMech: [
      LifeSpot(LifePart.eye, Offset(0.04, -0.28), 0.14),
      LifeSpot(LifePart.beacon, Offset(0.9, 0.22), 0.07, delay: 0.25),
    ],
    DeviceModel.miningDrill: [
      LifeSpot(LifePart.rotor, Offset(-0.71, 0.3), 0.2, count: 4),
      LifeSpot(LifePart.beacon, Offset(-0.25, -0.45), 0.07, delay: 0.1),
    ],
    DeviceModel.plasmaGlobe: [
      LifeSpot(LifePart.arc, Offset(0, -0.27), 0.42),
      LifeSpot(LifePart.core, Offset(0, -0.27), 0.12),
    ],
    DeviceModel.plasmaTurbine: [
      LifeSpot(LifePart.rotor, Offset(-0.6, -0.02), 0.34, count: 8),
      LifeSpot(LifePart.core, Offset(0.75, -0.18), 0.24, delay: 0.25),
    ],
    DeviceModel.robotArm: [
      LifeSpot(LifePart.beacon, Offset(0.58, -0.33), 0.07, delay: 0.15),
      LifeSpot(LifePart.core, Offset(-0.08, 0.62), 0.18),
    ],
    DeviceModel.satellite: [
      LifeSpot(LifePart.beacon, Offset(0.4, -0.79), 0.07),
      LifeSpot(LifePart.core, Offset(0, 0), 0.14, delay: 0.1),
      LifeSpot(LifePart.screen, Offset(0.13, -0.58), 0.16, delay: 0.25),
    ],
    DeviceModel.solarRover: [
      LifeSpot(LifePart.eye, Offset(0.5, -0.71), 0.09),
      LifeSpot(LifePart.screen, Offset(-0.2, -0.45), 0.3, delay: 0.15),
    ],
    DeviceModel.starShuttle: [
      LifeSpot(LifePart.core, Offset(0, 0.62), 0.32),
      LifeSpot(LifePart.beacon, Offset(0, -0.46), 0.06, delay: 0.2),
    ],
    DeviceModel.teslaCoil: [
      LifeSpot(LifePart.arc, Offset(0, -0.79), 0.45),
      LifeSpot(LifePart.core, Offset(0, -0.79), 0.16),
    ],
  };

  /// Seconds a shutdown animation runs after power is lost.
  static const double shutdown = 0.9;

  /// Seconds a rotor takes to reach full speed.
  static const double spinUp = 0.8;

  /// Small lift a device makes as it powers on (robots stand up, motors
  /// jolt), in box units, and how long it takes.
  static const double startLift = 0.05;
  static const double startLength = 0.4;

  /// The start-up jolt at [since] seconds: up, then settled (no squash).
  static double lift(double? since) {
    if (since == null || since >= startLength) return 0;
    final k = since / startLength;
    return -startLift * math.sin(math.pi * k) * (1 - 0.4 * k);
  }

  /// Draws every part of [x]'s device, in the illustration's box.
  static void paint(DeviceInk x) {
    final list = spots[x.s.device];
    if (list == null) return;
    for (final spot in list) {
      if (x.s.calm) {
        _steady(x, spot);
      } else {
        _part(x, spot);
      }
    }
  }

  /// Reduced motion: the running look without movement (no spin, blink,
  /// arcs or sweeps), and no shutdown animation.
  static void _steady(DeviceInk x, LifeSpot spot) {
    if (!x.s.on || x.s.wrong) return;
    switch (spot.part) {
      case LifePart.eye:
      case LifePart.beacon:
        LifeInk.glow(x, spot.at, spot.size * 2, x.energy, 0.4);
      case LifePart.bulb || LifePart.neon:
        LifeInk.bulb(x, spot, 10, null, neon: false);
      case LifePart.meter:
        LifeInk.meter(x, spot, 10, null);
      case LifePart.core || LifePart.arc || LifePart.screen:
        LifeInk.glow(x, spot.at, spot.size * 1.2, x.energy, 0.4);
      case LifePart.rotor:
        LifeInk.glow(x, spot.at, spot.size * 0.45, x.energy, 0.4);
      case LifePart.beam:
        LifeInk.beam(x, spot, 10, null);
    }
  }

  static void _part(DeviceInk x, LifeSpot spot) {
    final s = x.s;
    final since = s.since == null ? null : s.since! - spot.delay;
    final off = s.offFor;
    // Running, starting (after its delay) or shutting down; else dark.
    final running = s.on && !s.wrong && (since == null || since >= 0);
    if (!running && (off == null || off >= shutdown)) return;
    final up = since ?? 10.0;
    switch (spot.part) {
      case LifePart.eye:
        LifeInk.eye(x, spot, running ? up : null, off);
      case LifePart.bulb:
        LifeInk.bulb(x, spot, running ? up : null, off, neon: false);
      case LifePart.neon:
        LifeInk.bulb(x, spot, running ? up : null, off, neon: true);
      case LifePart.rotor:
        LifeInk.rotor(x, spot, running ? up : null, off);
      case LifePart.meter:
        LifeInk.meter(x, spot, running ? up : null, off);
      case LifePart.core:
        LifeInk.core(x, spot, running ? up : null, off);
      case LifePart.arc:
        if (running) LifeInk.arc(x, spot, up);
      case LifePart.beam:
        LifeInk.beam(x, spot, running ? up : null, off);
      case LifePart.beacon:
        if (running) LifeInk.beacon(x, spot, up);
      case LifePart.screen:
        if (running) LifeInk.screen(x, spot, up);
    }
  }
}
