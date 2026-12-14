import 'package:snap_circuit/game/circuit/receiver.dart';

/// The SNAP CIRCUIT devices as players know them (GDD §13, D-055, D-072).
///
/// The puzzle engine knows four receiver kinds ([DeviceKind]). The ten
/// original models appear as sector milestones on the map and in the
/// collection. The twenty expansion models (Phase 17, D-072) are
/// **visual variants** of those four kinds: each belongs to a [family]
/// and a campaign [world], and changes only how a receiver looks, never
/// the puzzle, its solution or its move budget.
enum DeviceModel {
  source('Power Source'),
  lamp('Basic Lamp'),
  robot('Mini Robot'),
  fan('Cooling Fan'),
  battery('Energy Battery'),
  neonLamp('Neon Lamp'),
  industrialFan('Industrial Fan'),
  powerCell('Power Cell'),
  advancedRobot('Advanced Robot'),
  generator('Energy Generator'),
  circuitCore('Circuit Core'),

  // Expansion (Phase 17, D-072): one per world, in world order.
  chargingStation('Charging Station', DeviceKind.battery, 0),
  electricMotor('Electric Motor', DeviceKind.fan, 1),
  helperDrone('Helper Drone', DeviceKind.robot, 2),
  capacitorBank('Capacitor Bank', DeviceKind.battery, 3),
  holoSign('Holo Sign', DeviceKind.lamp, 4),
  teslaCoil('Tesla Coil', DeviceKind.lamp, 5),
  robotArm('Robot Arm', DeviceKind.robot, 6),
  solarRover('Solar Rover', DeviceKind.robot, 7),
  plasmaGlobe('Plasma Globe', DeviceKind.lamp, 8),
  miningDrill('Mining Drill', DeviceKind.fan, 9),
  quantumComputer('Quantum Computer', DeviceKind.lamp, 10),
  windTurbine('Wind Turbine', DeviceKind.fan, 11),
  maglevGyro('Maglev Gyro', DeviceKind.fan, 12),
  satellite('Relay Satellite', DeviceKind.battery, 13),
  fusionReactor('Fusion Reactor', DeviceKind.battery, 14),
  laserEmitter('Precision Laser', DeviceKind.lamp, 15),
  maintenanceMech('Maintenance Mech', DeviceKind.robot, 16),
  plasmaTurbine('Plasma Turbine', DeviceKind.fan, 17),
  starShuttle('Star Shuttle', DeviceKind.robot, 18),
  infinityCore('Infinity Core', DeviceKind.battery, 19);

  const DeviceModel(this.label, [this.family, this.world]);

  /// Display name (provisional copy, centralised here).
  final String label;

  /// The receiver kind an expansion model dresses; null for originals.
  final DeviceKind? family;

  /// 0-based campaign world that introduces an expansion model.
  final int? world;

  /// Whether this is one of the twenty Phase 17 expansion models.
  bool get isExpansion => world != null;

  /// The model drawn for a board receiver of [kind] (original look).
  static DeviceModel fromKind(DeviceKind kind) => switch (kind) {
    DeviceKind.lamp => lamp,
    DeviceKind.robot => robot,
    DeviceKind.fan => fan,
    DeviceKind.battery => battery,
  };

  /// The ten original collectable devices, in milestone order. Sector
  /// milestones cycle through these, exactly as before Phase 17.
  static List<DeviceModel> get original => const [
    lamp,
    robot,
    fan,
    battery,
    neonLamp,
    industrialFan,
    powerCell,
    advancedRobot,
    generator,
    circuitCore,
  ];

  /// The expansion models in world order.
  static List<DeviceModel> get expansion =>
      values.where((d) => d.isExpansion).toList(growable: false);

  /// Devices in collection order (the power source is not collected).
  static List<DeviceModel> get collectable =>
      values.where((d) => d != source).toList(growable: false);
}
