import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/celebrations/celebration_timeline.dart';
import 'package:snap_circuit/features/celebrations/sector_complete_painter.dart';
import 'package:snap_circuit/features/celebrations/sig_milestone_stage.dart';
import 'package:snap_circuit/features/celebrations/world_complete_painter.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/milestones/milestone.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';

/// The full-screen milestones (Phase 18D): a sector of a world completed
/// (the next one opened), a world completed (the next one opened), and
/// the final world, which completes the campaign. Every line is read
/// from the milestone's real progression data; nothing is awarded here.
class SigMilestoneScene extends StatelessWidget {
  const SigMilestoneScene({
    required this.milestone,
    required this.t,
    required this.time,
    required this.onContinue,
    this.position,
    this.still = false,
    super.key,
  });

  final Milestone milestone;
  final double t;
  final double time;
  final VoidCallback onContinue;
  final String? position;
  final bool still;

  /// Whether [m] plays full screen here (not as a card).
  static bool handles(Milestone m) =>
      m is ZoneMilestone || m is WorldMilestone || m is CampaignMilestone;

  /// How long the reveal of [m] lasts: a world takes longer than a sector.
  static Duration revealOf(Milestone m) => switch (m) {
    // The campaign finale takes its time: it closes 10,000 levels.
    CampaignMilestone() => const Duration(milliseconds: 4200),
    WorldMilestone() => const Duration(milliseconds: 3400),
    _ => const Duration(milliseconds: 2800),
  };

  static OhmiAct actOf(Milestone m, double t) {
    if (t < CelebrationTimeline.chargeStart) return OhmiAct.idle;
    if (t < CelebrationTimeline.ignite) return OhmiAct.watch;
    return m is ZoneMilestone ? OhmiAct.proud : OhmiAct.celebrate;
  }

  /// The copy of [m], from its real progression data.
  static MilestoneCopy copyOf(Milestone m) => switch (m) {
    ZoneMilestone(:final world, :final inWorld, :final firstLevel) => (
      tag: 'SECTOR $inWorld COMPLETE',
      title: CampaignStructure.worldName(world).toUpperCase(),
      subtitle:
          'WORLD ${world + 1} · $inWorld OF '
          '${CampaignStructure.sectorsPerWorld} SECTORS POWERED',
      opened: 'SECTOR ${inWorld + 1} UNLOCKED',
      detail:
          'Levels $firstLevel–'
          '${firstLevel + CampaignStructure.levelsPerSector - 1} are live.',
      progress:
          'WORLD ${world + 1} · SECTOR ${inWorld + 1} OF '
          '${CampaignStructure.sectorsPerWorld}',
      action: 'ENTER SECTOR ${inWorld + 1}',
    ),
    WorldMilestone(:final world, :final worlds, :final name) => (
      tag: 'WORLD $world COMPLETE',
      title: CampaignStructure.worldName(world - 1).toUpperCase(),
      subtitle: 'ALL ${CampaignStructure.sectorsPerWorld} SECTORS POWERED',
      opened: 'NEW WORLD · ${name.toUpperCase()}',
      detail:
          'World ${world + 1} is online. '
          '${CampaignStructure.sectorsPerWorld} new sectors to power.',
      progress: 'WORLD ${world + 1} OF $worlds',
      action: 'ENTER WORLD ${world + 1}',
    ),
    CampaignMilestone(:final levels, :final stars) => (
      tag: 'FINAL WORLD COMPLETE',
      title: 'CAMPAIGN COMPLETE',
      subtitle: CampaignStructure.worldName(CampaignStructure.worlds - 1)
          .toUpperCase(),
      opened: '$levels LEVELS POWERED',
      detail: 'Every sector is powered. The whole grid is yours.',
      progress: '$stars STARS EARNED',
      action: 'CONTINUE',
    ),
    _ => throw ArgumentError.value(m, 'milestone', 'not a full-screen one'),
  };

  @override
  Widget build(BuildContext context) {
    const p = SignaturePalette.darkMode;
    final m = milestone;
    final (painter, segments, filled) = switch (m) {
      ZoneMilestone(:final world, :final inWorld, :final featured) => (
        SectorCompletePainter(
          palette: p,
          t: t,
          time: time,
          sectors: CampaignStructure.sectorsPerWorld,
          done: inWorld,
          island: worldRasters.of(world),
          device: deviceRasters.of(featured),
        ),
        CampaignStructure.sectorsPerWorld,
        inWorld + 1,
      ),
      WorldMilestone(:final world, :final worlds) => (
        WorldCompletePainter(
          palette: p,
          t: t,
          time: time,
          island: worldRasters.of(world - 1),
          next: worldRasters.of(world),
          crest: trophyRasters.of(TrophyArt.trophy),
          still: still,
        ),
        worlds,
        world + 1,
      ),
      _ => (
        WorldCompletePainter(
          palette: p,
          t: t,
          time: time,
          island: worldRasters.of(CampaignStructure.worlds - 1),
          crest: trophyRasters.of(TrophyArt.trophy),
          still: still,
        ),
        CampaignStructure.worlds,
        CampaignStructure.worlds,
      ),
    };
    return SigMilestoneStage(
      copy: copyOf(m),
      painter: painter,
      t: t,
      time: time,
      act: actOf(m, t),
      segments: segments,
      filled: filled,
      tone: m is ZoneMilestone ? p.gold : p.coin,
      position: position,
      still: still,
      finale: m is CampaignMilestone,
      onContinue: onContinue,
    );
  }
}
