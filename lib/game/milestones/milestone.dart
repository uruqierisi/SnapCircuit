import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';

/// A meaningful moment worth a celebration (Phase 11.5, D-065). Each is
/// derived from persisted progress and identified by a stable [key], so
/// it is presented once and never again (replays included). Milestones
/// carry no rewards: celebrations change nothing in the economy.
sealed class Milestone {
  const Milestone();

  /// Stable identity, stored once the celebration has been presented.
  String get key;
}

/// [device] joined the collection (its sector milestone was cleared).
final class DeviceMilestone extends Milestone {
  const DeviceMilestone({
    required this.device,
    required this.collected,
    required this.total,
  });

  final DeviceModel device;

  /// Devices collected now, including this one, out of [total].
  final int collected;
  final int total;

  @override
  String get key => 'device:${device.name}';
}

/// Campaign [sector] (0-based) opened: its first level became playable.
final class SectorMilestone extends Milestone {
  const SectorMilestone({
    required this.sector,
    required this.sectors,
    required this.firstLevel,
    required this.lastLevel,
    required this.featured,
  });

  final int sector;
  final int sectors;
  final int firstLevel;
  final int lastLevel;

  /// The device waiting at this sector's milestone level.
  final DeviceModel featured;

  @override
  String get key => 'sector:$sector';
}

/// Sector [sector] (global, 1…99) of the 10,000-level campaign opened:
/// level `sector * 100 + 1` became playable (Phase 16, D-070). Sectors
/// that open a new world are [WorldMilestone]s instead.
final class ZoneMilestone extends Milestone {
  const ZoneMilestone({required this.sector, required this.featured});

  final int sector;

  /// The device shown on the network art.
  final DeviceModel featured;

  int get world => CampaignStructure.worldOf(firstLevel);

  /// 0-based sector inside its world.
  int get inWorld => sector % CampaignStructure.sectorsPerWorld;
  int get firstLevel => CampaignStructure.firstOfSector(sector);
  int get lastLevel => firstLevel + CampaignStructure.levelsPerSector - 1;

  @override
  String get key => 'zone:$sector';
}

/// World [world] (0-based, 1…19) opened: its first level became playable.
final class WorldMilestone extends Milestone {
  const WorldMilestone({required this.world, required this.worlds});

  final int world;

  /// Worlds in the campaign.
  final int worlds;

  String get name => CampaignStructure.worldName(world);
  int get firstLevel => CampaignStructure.firstOfWorld(world);

  @override
  String get key => 'world:$world';
}

/// [levels] campaign levels completed (1,000, 2,500, 5,000, 7,500).
final class LandmarkMilestone extends Milestone {
  const LandmarkMilestone({required this.levels, required this.stars});

  final int levels;
  final int stars;

  @override
  String get key => 'landmark:$levels';
}

/// Every milestone of power event [eventId] was reached.
final class EventMilestoneReached extends Milestone {
  const EventMilestoneReached({required this.eventId, required this.title});

  final String eventId;
  final String title;

  @override
  String get key => 'event:$eventId';
}

/// Every campaign level is complete.
final class CampaignMilestone extends Milestone {
  const CampaignMilestone({required this.levels, required this.stars});

  final int levels;
  final int stars;

  /// Per length: finishing the original 100-level campaign (key
  /// `campaign`, stored by earlier versions) never hides finishing all
  /// 10,000.
  @override
  String get key => levels == 100 ? 'campaign' : 'campaign:$levels';
}
