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

  @override
  String get key => 'campaign';
}
