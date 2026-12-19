import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/features/celebrations/celebration_timeline.dart';
import 'package:snap_circuit/features/celebrations/sig_celebration_ohmi.dart';
import 'package:snap_circuit/features/celebrations/sig_celebration_overlay.dart';
import 'package:snap_circuit/features/events/sig_event_icons.dart';
import 'package:snap_circuit/features/progression/sig_device_detail.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/milestones/milestone.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';
import 'package:snap_circuit/shared/signature/sig_button.dart';

/// One celebration (Phase 11.5): a tag, the real name, the art stage,
/// real progress and the actions. [t] is the reveal progress.
class SigCelebrationCard extends StatelessWidget {
  const SigCelebrationCard({
    required this.palette,
    required this.milestone,
    required this.t,
    required this.time,
    required this.onContinue,
    this.position,
    this.onViewCollection,
    this.still = false,
    super.key,
  });

  final SignaturePalette palette;
  final Milestone milestone;
  final double t;
  final double time;

  /// "1 OF 2" when several celebrations are queued.
  final String? position;
  final VoidCallback onContinue;
  final VoidCallback? onViewCollection;

  /// Reduced motion: Ohmi holds still.
  final bool still;

  static const double maxWidth = 400;

  ({String tag, Color tone, String name, String line, String action}) _copy(
    SignaturePalette p,
  ) => switch (milestone) {
    DeviceMilestone(:final device) => (
      tag: 'NEW DEVICE UNLOCKED',
      tone: p.success,
      name: device.label.toUpperCase(),
      line: SigDeviceDetail.describe(device),
      action: 'CONTINUE',
    ),
    // The original 100 levels' ten named units are checkpoints of
    // World 1 · Sector 1 (Phase 18B, one hierarchy with level 101 on).
    SectorMilestone(:final sector) => (
      tag: 'CHECKPOINT REACHED',
      tone: p.accent,
      name: CampaignSectors.nameOf(sector).toUpperCase(),
      line: 'A new part of the network is live.',
      action: 'CONTINUE',
    ),
    ZoneMilestone(:final world, :final inWorld, :final firstLevel) => (
      tag: 'SECTOR UNLOCKED',
      tone: p.accent,
      name:
          '${CampaignStructure.worldName(world).toUpperCase()} · '
          'SECTOR ${inWorld + 1}',
      line: 'Levels $firstLevel–${firstLevel + 99} are live.',
      action: 'ENTER SECTOR',
    ),
    WorldMilestone(:final name, :final world) => (
      tag: 'NEW WORLD UNLOCKED',
      tone: p.gold,
      name: name.toUpperCase(),
      line: 'World ${world + 1} is online. Five new sectors to power.',
      action: 'ENTER WORLD',
    ),
    LandmarkMilestone(:final levels) => (
      tag: 'LANDMARK REACHED',
      tone: p.coin,
      name: '$levels LEVELS POWERED',
      line: 'A landmark for the whole network. Keep the current flowing.',
      action: 'CONTINUE',
    ),
    EventMilestoneReached(:final title) => (
      tag: 'EVENT COMPLETE',
      tone: p.coin,
      name: title.toUpperCase(),
      line: 'Every crate reached. Open them in Power Events.',
      action: 'CONTINUE',
    ),
    CampaignMilestone() => (
      tag: 'NETWORK RESTORED',
      tone: p.coin,
      name: 'CAMPAIGN COMPLETE',
      line: 'Every sector is powered. The whole grid is yours.',
      action: 'CONTINUE',
    ),
  };

  /// Progress label, and the bar from → to (0…1) with its segments.
  ({String label, double from, double to, int segments})? _progress() =>
      switch (milestone) {
        DeviceMilestone(:final collected, :final total) => (
          label: 'DEVICE COLLECTION · $collected / $total',
          from: (collected - 1) / total,
          to: collected / total,
          segments: 0,
        ),
        SectorMilestone(
          :final sector,
          :final sectors,
          :final firstLevel,
          :final lastLevel,
        ) =>
          (
            label:
                'SECTOR 1 · CHECKPOINT ${sector + 1} OF $sectors · '
                'LEVELS $firstLevel–$lastLevel',
            from: sector / sectors,
            to: (sector + 1) / sectors,
            segments: sectors,
          ),
        ZoneMilestone(:final world, :final inWorld) => (
          label:
              'WORLD ${world + 1} · SECTOR ${inWorld + 1} OF '
              '${CampaignStructure.sectorsPerWorld}',
          from: inWorld / CampaignStructure.sectorsPerWorld,
          to: (inWorld + 1) / CampaignStructure.sectorsPerWorld,
          segments: CampaignStructure.sectorsPerWorld,
        ),
        WorldMilestone(:final world, :final worlds) => (
          label: 'WORLD ${world + 1} OF $worlds',
          from: world / worlds,
          to: (world + 1) / worlds,
          segments: worlds,
        ),
        LandmarkMilestone(:final levels, :final stars) => (
          label:
              '$levels OF ${CampaignStructure.levels} LEVELS · '
              '$stars STARS',
          from: (levels - 1) / CampaignStructure.levels,
          to: levels / CampaignStructure.levels,
          segments: 0,
        ),
        CampaignMilestone(:final levels, :final stars) => (
          label: '$levels LEVELS · $stars STARS',
          from: 1,
          to: 1,
          segments: 0,
        ),
        EventMilestoneReached() => null,
      };

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final copy = _copy(p);
    final enter = CelebrationTimeline.enter(t);
    final details = CelebrationTimeline.details(t);
    final buttons = CelebrationTimeline.buttons(t);
    final progress = _progress();
    final usable = t >= 1 || buttons >= 1;
    return Opacity(
      opacity: enter,
      child: Transform.scale(
        scale: 0.92 + 0.08 * enter,
        child: SigCelebrationOhmi(
          milestone: milestone,
          enter: enter,
          still: still,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxWidth),
            child: Container(
              padding: const EdgeInsets.fromLTRB(
                Space.lg,
                Space.lg,
                Space.lg,
                Space.md,
              ),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(SigRadii.sheet),
                border: Border.all(color: copy.tone, width: 2.5),
                boxShadow: [BoxShadow(color: p.shadow, blurRadius: 30)],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (position case final pos?)
                    Text(
                      pos,
                      style: SigType.label.copyWith(
                        color: p.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  const SizedBox(height: Space.xs),
                  _Tag(palette: p, text: copy.tag, tone: copy.tone),
                  const SizedBox(height: Space.sm),
                  Text(
                    copy.name,
                    textAlign: TextAlign.center,
                    style: SigType.headline.copyWith(
                      color: p.text,
                      fontSize: 30,
                    ),
                  ),
                  AspectRatio(
                    aspectRatio: switch (milestone) {
                      SectorMilestone() || ZoneMilestone() => 1.5,
                      // A new world gets the tallest stage.
                      WorldMilestone() => 0.95,
                      _ => 1.15,
                    },
                    child: CustomPaint(
                      painter: celebrationPainter(milestone, p, t, time, (
                        c,
                        extent,
                        lit,
                        _,
                      ) {
                        c
                          ..save()
                          ..scale(extent);
                        SigEventIcons.reactor(c, p, fill: lit);
                        c.restore();
                      }),
                    ),
                  ),
                  Opacity(
                    opacity: details,
                    child: Column(
                      children: [
                        Text(
                          copy.line,
                          textAlign: TextAlign.center,
                          style: SigType.body.copyWith(color: p.text),
                        ),
                        if (progress != null) ...[
                          const SizedBox(height: Space.md),
                          Text(
                            progress.label,
                            textAlign: TextAlign.center,
                            style: SigType.label.copyWith(
                              color: p.textMuted,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: Space.sm),
                          _Bar(
                            palette: p,
                            tone: copy.tone,
                            value:
                                progress.from +
                                (progress.to - progress.from) *
                                    CelebrationTimeline.bar(t),
                            segments: progress.segments,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: Space.lg),
                  Opacity(
                    opacity: buttons,
                    child: IgnorePointer(
                      ignoring: !usable,
                      child: Column(
                        children: [
                          SigButton(
                            palette: p,
                            label: copy.action,
                            colour:
                                milestone is SectorMilestone ||
                                    milestone is ZoneMilestone
                                ? p.accent
                                : p.success,
                            onPressed: onContinue,
                          ),
                          if (onViewCollection case final view?)
                            TextButton(
                              onPressed: view,
                              child: Text(
                                'VIEW COLLECTION',
                                style: SigType.label.copyWith(color: p.text),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.palette, required this.text, required this.tone});

  final SignaturePalette palette;
  final String text;
  final Color tone;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 5),
    decoration: BoxDecoration(
      color: tone.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(SigRadii.chip),
      border: Border.all(color: tone.withValues(alpha: 0.6)),
    ),
    child: Text(
      text,
      style: SigType.label.copyWith(color: palette.text, fontSize: 12),
    ),
  );
}

/// A progress bar; with [segments] it is split like the map's sectors.
class _Bar extends StatelessWidget {
  const _Bar({
    required this.palette,
    required this.tone,
    required this.value,
    required this.segments,
  });

  final SignaturePalette palette;
  final Color tone;
  final double value;
  final int segments;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    if (segments <= 0) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(SigRadii.chip),
        child: LinearProgressIndicator(
          value: value.clamp(0.0, 1.0),
          minHeight: 10,
          color: tone,
          backgroundColor: p.surfaceEdge,
        ),
      );
    }
    return Row(
      children: [
        for (var i = 0; i < segments; i++) ...[
          if (i > 0) const SizedBox(width: Space.xs),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(SigRadii.chip),
              child: LinearProgressIndicator(
                value: (value * segments - i).clamp(0.0, 1.0),
                minHeight: 8,
                color: tone,
                backgroundColor: p.surfaceEdge,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
