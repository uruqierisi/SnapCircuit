import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';

/// Device Collection Album views (Phase 17, D-072): a collected device
/// shows NEW until the player opens its card. Purely cosmetic.
extension PlayerAlbum on PlayerState {
  bool isNewDevice(DeviceModel device, ProgressView view) =>
      device != DeviceModel.source &&
      view.isRevealed(device) &&
      !rewards.seenDevices.contains(device.name);

  int newDevices(ProgressView view) =>
      DeviceModel.collectable.where((d) => isNewDevice(d, view)).length;

  /// Marks [device] as seen; unchanged when it already was.
  PlayerState markDeviceSeen(DeviceModel device) {
    if (rewards.seenDevices.contains(device.name)) return this;
    return copyWith(
      rewards: rewards.copyWith(
        seenDevices: {...rewards.seenDevices, device.name},
      ),
    );
  }
}
