import 'package:snap_circuit/game/circuit/receiver.dart';

/// The eleven SNAP CIRCUIT devices as players know them (GDD §12, D-055).
/// The puzzle engine knows four receiver kinds ([DeviceKind]); the other
/// models appear as sector milestones on the map and in the collection.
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
  circuitCore('Circuit Core');

  const DeviceModel(this.label);

  /// Display name (placeholder copy until the owner approves final text).
  final String label;

  /// The model drawn for a board receiver of [kind].
  static DeviceModel fromKind(DeviceKind kind) => switch (kind) {
    DeviceKind.lamp => lamp,
    DeviceKind.robot => robot,
    DeviceKind.fan => fan,
    DeviceKind.battery => battery,
  };

  /// Devices in collection order (the power source is not collected).
  static List<DeviceModel> get collectable =>
      values.where((d) => d != source).toList(growable: false);
}
