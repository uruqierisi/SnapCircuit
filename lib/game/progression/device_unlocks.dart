import 'package:snap_circuit/game/circuit/receiver.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';

/// When each device joins the collection, and how expansion devices
/// appear on boards (Phase 17, D-072). Pure presentation rules: nothing
/// here changes a level, its solution, its move budget or a reward.
abstract final class DeviceUnlocks {
  /// Levels into its world at which an expansion device is collected:
  /// the middle of the world, so World 1's device arrives at level 250,
  /// well past the original 100 levels.
  static const int worldOffset = CampaignStructure.levelsPerWorld ~/ 2;

  /// The level whose completion collects [device] in a campaign of
  /// [levels] levels, or null when that campaign never reaches it.
  static int? levelOf(DeviceModel device, {required int levels}) {
    final world = device.world;
    if (world == null) {
      return CampaignSectors.milestoneOf(device, levels: levels);
    }
    final level = world * CampaignStructure.levelsPerWorld + worldOffset;
    return level <= levels ? level : null;
  }

  /// The expansion device collected by completing [level], if any.
  static DeviceModel? expansionAt(int level) {
    if (level % CampaignStructure.levelsPerWorld != worldOffset) return null;
    final world = CampaignStructure.worldOf(level);
    for (final d in DeviceModel.expansion) {
      if (d.world == world) return d;
    }
    return null;
  }

  /// The model drawn for the receiver at [index] of campaign level
  /// [level] of [kind]. Levels up to and including an expansion device's
  /// unlock level keep the original look; after it, receivers of its
  /// family rotate deterministically among the original model and every
  /// unlocked variant. Daily challenges ([level] null) keep the original.
  static DeviceModel boardModel(DeviceKind kind, int? level, int index) {
    final base = DeviceModel.fromKind(kind);
    if (level == null) return base;
    final pool = [
      base,
      for (final d in DeviceModel.expansion)
        if (d.family == kind && _unlockLevel(d) < level) d,
    ];
    if (pool.length == 1) return base;
    final pick = (level * 31 + index * 17) % pool.length;
    return pool[pick];
  }

  static int _unlockLevel(DeviceModel expansion) =>
      (expansion.world ?? 0) * CampaignStructure.levelsPerWorld + worldOffset;
}
