import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/features/celebrations/celebration_painters.dart';
import 'package:snap_circuit/features/celebrations/celebration_timeline.dart';
import 'package:snap_circuit/features/celebrations/discovery_lab_painter.dart';
import 'package:snap_circuit/features/progression/sig_device_detail.dart';
import 'package:snap_circuit/features/rewards/scene_frame.dart';
import 'package:snap_circuit/game/milestones/milestone.dart';
import 'package:snap_circuit/shared/signature/sig_button.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';

/// A new device arrives in Ohmi's Discovery Lab (Phase 18C), full screen
/// in place of the old unlock card: the device stands dark on the
/// activation platform, Ohmi throws the switch, energy runs in from the
/// floor sockets, the lamp and platform light, the device switches on and
/// shows its own activation, then its name, what it does and the real
/// collection progress settle in. [t] is the reveal (CelebrationTimeline);
/// the owner skips it on a tap and queues several devices.
class SigDiscoveryLab extends StatelessWidget {
  const SigDiscoveryLab({
    required this.milestone,
    required this.t,
    required this.time,
    required this.onContinue,
    this.onViewCollection,
    this.position,
    this.still = false,
    super.key,
  });

  final DeviceMilestone milestone;
  final double t;
  final double time;
  final VoidCallback onContinue;
  final VoidCallback? onViewCollection;

  /// "1 OF 2" when several devices are queued.
  final String? position;
  final bool still;

  static OhmiAct actAt(double t) => t < CelebrationTimeline.chargeStart
      ? OhmiAct.watch
      : t < CelebrationTimeline.ignite
      ? OhmiAct.operate
      : t < 0.8
      ? OhmiAct.discover
      : OhmiAct.proud;

  @override
  Widget build(BuildContext context) {
    const p = SignaturePalette.darkMode;
    final m = milestone;
    final details = CelebrationTimeline.details(t);
    final buttons = CelebrationTimeline.buttons(t);
    final usable = t >= 1 || buttons >= 1;
    final pad = MediaQuery.paddingOf(context);
    return Material(
      color: p.backgroundTop,
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final f = SceneFrame(size);
          final ohmi = math.min(150.0, size.width * 0.36);
          final floor = f.at(0, SceneFixtures.labPlatform.dy + 0.06).dy;
          return Stack(
            children: [
              const Positioned.fill(
                child: SceneBackdrop(
                  scene: 'discovery_lab',
                  top: 0.25,
                  bottom: 0.62,
                ),
              ),
              Positioned.fill(
                child: CustomPaint(
                  painter: DiscoveryLabPainter(
                    frame: f,
                    t: t,
                    time: time,
                    art: deviceArt(m.device, p),
                    style: labStyleOf(m.device),
                    colour: p.energyOf(0),
                    warm: p.gold,
                  ),
                ),
              ),
              Positioned(
                left: -ohmi * 0.08,
                top: floor - ohmi * 0.95,
                child: ExcludeSemantics(
                  child: SigOhmiActor(
                    act: actAt(t),
                    height: ohmi,
                    time: time,
                    look: const Offset(0.9, -0.3),
                    still: still,
                  ),
                ),
              ),
              Positioned(
                left: Space.lg,
                right: Space.lg,
                top: pad.top + Space.md,
                child: Column(
                  children: [
                    if (position case final pos?)
                      Text(
                        pos,
                        style: SigType.label.copyWith(color: p.textMuted),
                      ),
                    const SizedBox(height: Space.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.md,
                        vertical: Space.xs,
                      ),
                      decoration: BoxDecoration(
                        color: p.surface.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(SigRadii.chip),
                        border: Border.all(color: p.gold, width: 1.5),
                      ),
                      child: Text(
                        'NEW DEVICE DISCOVERED',
                        textAlign: TextAlign.center,
                        style: SigType.label.copyWith(
                          color: p.gold,
                          letterSpacing: 2,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: Space.lg,
                right: Space.lg,
                bottom: pad.bottom + Space.md,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Opacity(opacity: details, child: _details(p)),
                    const SizedBox(height: Space.lg),
                    Opacity(
                      opacity: buttons,
                      child: IgnorePointer(
                        ignoring: !usable,
                        child: Column(
                          children: [
                            SigButton(
                              palette: p,
                              label: 'CONTINUE',
                              colour: p.success,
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
            ],
          );
        },
      ),
    );
  }

  Widget _details(SignaturePalette p) {
    final m = milestone;
    final bar = CelebrationTimeline.bar(t);
    final value = ((m.collected - 1) + bar) / m.total;
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            m.device.label.toUpperCase(),
            maxLines: 1,
            style: SigType.headline.copyWith(
              color: p.text,
              fontSize: 32,
              shadows: [Shadow(color: p.shadow, blurRadius: 10)],
            ),
          ),
        ),
        const SizedBox(height: Space.xs),
        Text(
          SigDeviceDetail.describe(m.device),
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: SigType.body.copyWith(color: p.text, fontSize: 15),
        ),
        const SizedBox(height: Space.md),
        Text(
          'DEVICE COLLECTION · ${m.collected} / ${m.total}',
          style: SigType.label.copyWith(color: p.textMuted, fontSize: 12),
        ),
        const SizedBox(height: Space.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(SigRadii.chip),
          child: LinearProgressIndicator(
            value: value.clamp(0.0, 1.0),
            minHeight: 10,
            color: p.success,
            backgroundColor: p.surfaceEdge,
          ),
        ),
      ],
    );
  }
}
