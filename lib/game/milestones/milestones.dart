import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/events/events_state.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/milestones/milestone.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/game/progression/device_unlocks.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';

/// Which milestones the saved progress has reached (Phase 11.5, D-065).
/// Pure and deterministic: the same save always gives the same list, in
/// presentation order (devices, then sectors, then events, then the
/// campaign), so a device and the sector it opens show one after another.
abstract final class Milestones {
  static const int _legacySectors =
      CampaignStructure.levelsPerSector ~/ CampaignSectors.size;

  static List<Milestone> achieved(
    ProgressState progress,
    Campaign campaign,
    EventsState events,
    EventConfig eventConfig,
  ) {
    final view = ProgressView.of(progress, campaign);
    final devices = DeviceModel.collectable
        .where((d) => DeviceUnlocks.levelOf(d, levels: view.levels) != null)
        .toList();
    final collected = devices.where(view.isRevealed).toList()
      ..sort(
        (a, b) => DeviceUnlocks.levelOf(
          a,
          levels: view.levels,
        )!.compareTo(DeviceUnlocks.levelOf(b, levels: view.levels)!),
      );
    final complete = view.completedLevels == view.levels;
    // The original ten 10-level sectors (levels 1–100) keep their own
    // milestones; past them, sectors are 100 levels long (Phase 16).
    final legacy = view.sectors < _legacySectors
        ? view.sectors
        : _legacySectors;
    final zones = CampaignStructure.sectorOf(view.levels) + 1;
    return [
      for (final (i, d) in collected.indexed)
        DeviceMilestone(device: d, collected: i + 1, total: devices.length),
      for (var s = 1; s < legacy; s++)
        if (view.unlockedLevel > s * CampaignSectors.size)
          SectorMilestone(
            sector: s,
            // The original ten sectors (the card reads "SECTOR 2 OF 10").
            sectors: legacy,
            firstLevel: s * CampaignSectors.size + 1,
            lastLevel: ((s + 1) * CampaignSectors.size).clamp(1, view.levels),
            featured: CampaignSectors.milestoneDevice(s),
          ),
      for (var z = 1; z < zones; z++)
        if (view.unlockedLevel > z * CampaignStructure.levelsPerSector)
          if (z % CampaignStructure.sectorsPerWorld == 0)
            WorldMilestone(
              world: z ~/ CampaignStructure.sectorsPerWorld,
              worlds: CampaignStructure.worldOf(view.levels) + 1,
            )
          else
            ZoneMilestone(
              sector: z,
              featured: CampaignSectors.milestoneDevice(z),
            ),
      for (final landmark in CampaignStructure.landmarks)
        if (landmark < view.levels && view.completedLevels >= landmark)
          LandmarkMilestone(levels: landmark, stars: view.totalStars),
      for (final MapEntry(key: id, value: p) in events.progress.entries)
        if (eventConfig.byId(id) case final e?
            when p.value >= e.template.finalTarget)
          EventMilestoneReached(eventId: id, title: e.template.title),
      if (complete)
        CampaignMilestone(levels: view.levels, stars: view.totalStars),
    ];
  }
}
