import 'dart:async';

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/system_bars.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/features/celebrations/celebration_painters.dart';
import 'package:snap_circuit/features/celebrations/celebration_timeline.dart';
import 'package:snap_circuit/features/celebrations/discovery_lab_painter.dart';
import 'package:snap_circuit/features/celebrations/milestone_sequence.dart';
import 'package:snap_circuit/features/celebrations/sector_network_painter.dart';
import 'package:snap_circuit/features/celebrations/sig_celebration_card.dart';
import 'package:snap_circuit/features/celebrations/sig_discovery_lab.dart';
import 'package:snap_circuit/features/celebrations/sig_milestone_scene.dart';
import 'package:snap_circuit/game/circuit/receiver.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/milestones/milestone.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

/// How the player left the celebrations.
enum CelebrationExit { continued, viewCollection }

/// Milestone celebrations, one card after another (Phase 11.5, D-065):
/// a device and the sector it opens arrive together and play in order.
/// A tap on the card skips its animation; reduced motion shows each card
/// already complete. Sound and haptics go through [feedback], which
/// honours the player's settings.
class SigCelebrationOverlay extends StatefulWidget {
  const SigCelebrationOverlay({
    required this.palette,
    required this.milestones,
    required this.still,
    required this.feedback,
    required this.onExit,
    super.key,
  });

  final SignaturePalette palette;
  final List<Milestone> milestones;
  final bool still;
  final SigFeedback feedback;
  final ValueChanged<CelebrationExit> onExit;

  /// One reveal.
  static const Duration reveal = Duration(milliseconds: 2600);

  @override
  State<SigCelebrationOverlay> createState() => _SigCelebrationOverlayState();
}

class _SigCelebrationOverlayState extends State<SigCelebrationOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: SigCelebrationOverlay.reveal,
  )..addListener(_beats);

  /// Ambient time for the lit art and drifting rays, after the reveal.
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  );

  int _index = 0;
  double _last = 0;
  bool _left = false;

  Milestone get _current => widget.milestones[_index];

  @override
  void initState() {
    super.initState();
    _start();
    // Repaint once the launch-time art arrives: a still (reduced motion)
    // card never repaints on its own.
    final art = whenArtLoaded();
    if (art != null) {
      unawaited(
        art.then((_) {
          if (mounted) setState(() {});
        }),
      );
    }
  }

  /// A collected expansion device speaks with its own voice; an original
  /// one sounds like its kind switching on in the lab (Part 2 §11).
  SigSound get _deviceSound => switch (_current) {
    DeviceMilestone(:final device) =>
      SigSound.voiceOf(device) ??
          switch (labStyleOf(device)) {
            DeviceKind.lamp => SigSound.labLamp,
            DeviceKind.fan => SigSound.labFan,
            DeviceKind.robot => SigSound.labRobot,
            DeviceKind.battery => SigSound.labGenerator,
          },
    _ => SigSound.deviceOn,
  };

  void _start() {
    _last = 0;
    _reveal.duration = SigMilestoneScene.handles(_current)
        ? SigMilestoneScene.revealOf(_current)
        : SigCelebrationOverlay.reveal;
    if (widget.still) {
      _reveal.value = 1;
      widget.feedback.play(_deviceSound);
      return;
    }
    _reveal.forward(from: 0);
    _ambient.repeat();
  }

  /// Sounds (and their haptics) at the reveal's beats.
  void _beats() {
    final t = _reveal.value;
    bool crossed(double at) => _last < at && t >= at;
    if (crossed(CelebrationTimeline.chargeStart)) {
      // In the Discovery Lab, Ohmi throws the switch.
      widget.feedback.play(
        _current is DeviceMilestone ? SigSound.labSwitch : SigSound.connect,
      );
    }
    // Sector Complete: each completed module clicks as the current
    // passes it (Phase 18D).
    if (_current case ZoneMilestone(:final inWorld)) {
      for (var i = 0; i < inWorld; i++) {
        final at = MilestoneSequence.nodeTime(i, inWorld);
        if (at != null && crossed(at)) widget.feedback.play(SigSound.junction);
      }
    }
    if (crossed(CelebrationTimeline.ignite)) {
      widget.feedback.play(switch (_current) {
        ZoneMilestone() => SigSound.sectorComplete,
        WorldMilestone() || CampaignMilestone() => SigSound.worldComplete,
        LandmarkMilestone() => SigSound.victory,
        _ => _deviceSound,
      });
    }
    if (crossed(CelebrationTimeline.barEnd)) {
      widget.feedback.play(SigSound.star);
    }
    _last = t;
  }

  /// Seconds into this reveal, continuing with the ambient loop after.
  double get _time =>
      _reveal.value * (_reveal.duration?.inMilliseconds ?? 0) / 1000 +
      _ambient.value * 60;

  void _skip() {
    if (!_reveal.isAnimating) return;
    _last = 1; // no late beats after a skip
    _reveal.value = 1;
  }

  void _continue() {
    if (_index + 1 < widget.milestones.length) {
      widget.feedback.play(SigSound.ui);
      setState(() => _index++);
      _start();
    } else {
      _leave(CelebrationExit.continued);
    }
  }

  void _leave(CelebrationExit exit) {
    if (_left) return;
    _left = true;
    widget.feedback.play(SigSound.ui);
    widget.onExit(exit);
  }

  @override
  void dispose() {
    _reveal.dispose();
    _ambient.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final count = widget.milestones.length;
    final position = count > 1 ? '${_index + 1} OF $count' : null;
    // A new device is discovered in the lab, full screen (Phase 18C).
    if (_current case final DeviceMilestone device) {
      return SigSystemBarsRegion(
        dark: true,
        child: GestureDetector(
          onTap: _skip,
          behavior: HitTestBehavior.opaque,
          child: AnimatedBuilder(
            animation: Listenable.merge([_reveal, _ambient]),
            builder: (context, _) => SigDiscoveryLab(
              key: ValueKey(device.key),
              milestone: device,
              t: _reveal.value,
              time: _time,
              position: position,
              still: widget.still,
              onContinue: _continue,
              onViewCollection: () => _leave(CelebrationExit.viewCollection),
            ),
          ),
        ),
      );
    }
    // Sectors and worlds complete full screen (Phase 18D).
    if (SigMilestoneScene.handles(_current)) {
      return SigSystemBarsRegion(
        dark: true,
        child: GestureDetector(
          onTap: _skip,
          behavior: HitTestBehavior.opaque,
          child: AnimatedBuilder(
            animation: Listenable.merge([_reveal, _ambient]),
            builder: (context, _) => SigMilestoneScene(
              key: ValueKey(_current.key),
              milestone: _current,
              t: _reveal.value,
              time: _time,
              position: position,
              still: widget.still,
              onContinue: _continue,
            ),
          ),
        ),
      );
    }
    return SigSystemBarsRegion(
      dark: true,
      child: Material(
        color: p.scrim,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Space.lg),
              child: GestureDetector(
                onTap: _skip,
                behavior: HitTestBehavior.opaque,
                child: AnimatedBuilder(
                  animation: Listenable.merge([_reveal, _ambient]),
                  builder: (context, _) {
                    final t = _reveal.value;
                    final time = _time;
                    return SigCelebrationCard(
                      key: ValueKey(_current.key),
                      palette: p,
                      milestone: _current,
                      t: t,
                      time: time,
                      position: position,
                      still: widget.still,
                      onContinue: _continue,
                      onViewCollection: _current is DeviceMilestone
                          ? () => _leave(CelebrationExit.viewCollection)
                          : null,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The art stage for [m].
CustomPainter celebrationPainter(
  Milestone m,
  SignaturePalette p,
  double t,
  double time,
  CelebrationArt eventArt,
) => switch (m) {
  SectorMilestone(
    :final sector,
    :final sectors,
    :final featured,
    :final firstLevel,
  ) =>
    SectorNetworkPainter(
      palette: p,
      t: t,
      time: time,
      sector: sector,
      sectors: sectors,
      featured: featured,
      world: CampaignStructure.worldOf(firstLevel),
    ),
  ZoneMilestone(:final inWorld, :final featured, :final world) =>
    SectorNetworkPainter(
      palette: p,
      t: t,
      time: time,
      sector: inWorld,
      sectors: CampaignStructure.sectorsPerWorld,
      featured: featured,
      world: world,
    ),
  // A new world shows its own island switching on (Phase 18.5).
  WorldMilestone(:final world) => CelebrationRevealPainter(
    palette: p,
    t: t,
    time: time,
    art: imageArt(worldRasters.of(world), deviceArt(DeviceModel.generator, p)),
    grand: true,
  ),
  LandmarkMilestone() => CelebrationRevealPainter(
    palette: p,
    t: t,
    time: time,
    art: imageArt(
      trophyRasters.of(TrophyArt.star),
      deviceArt(DeviceModel.powerCell, p),
    ),
  ),
  DeviceMilestone(:final device) => CelebrationRevealPainter(
    palette: p,
    t: t,
    time: time,
    art: deviceArt(device, p),
  ),
  EventMilestoneReached() => CelebrationRevealPainter(
    palette: p,
    t: t,
    time: time,
    art: imageArt(crateRasters.of(CrateArt.open), eventArt),
  ),
  CampaignMilestone() => CelebrationRevealPainter(
    palette: p,
    t: t,
    time: time,
    art: imageArt(
      trophyRasters.of(TrophyArt.trophy),
      deviceArt(DeviceModel.circuitCore, p),
    ),
  ),
};
