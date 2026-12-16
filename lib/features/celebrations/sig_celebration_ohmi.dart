import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/game/milestones/milestone.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';

/// Ohmi cheering from the corner of a celebration card (Phase 18.11):
/// happy for a new device or a landmark, proud for a new sector, and
/// star-struck for a new world or the whole campaign. Ohmi hops in with
/// the card's reveal [enter] (0…1) and never covers its text or buttons.
class SigCelebrationOhmi extends StatelessWidget {
  const SigCelebrationOhmi({
    required this.milestone,
    required this.enter,
    required this.still,
    required this.child,
    super.key,
  });

  final Milestone milestone;
  final double enter;
  final bool still;
  final Widget child;

  static const double height = 86;

  static MascotEmote emoteOf(Milestone m) => switch (m) {
    DeviceMilestone() ||
    LandmarkMilestone() ||
    EventMilestoneReached() => MascotEmote.happy,
    SectorMilestone() || ZoneMilestone() => MascotEmote.proud,
    WorldMilestone() || CampaignMilestone() => MascotEmote.starstruck,
  };

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      child,
      Positioned(
        left: -14,
        top: -height * 0.62 + (1 - enter) * 24,
        height: height,
        child: ExcludeSemantics(
          child: IgnorePointer(
            child: Opacity(
              opacity: enter.clamp(0.0, 1.0),
              child: SigMascot(
                height: height,
                still: still,
                pose: MascotPose.cheer,
                emote: emoteOf(milestone),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
