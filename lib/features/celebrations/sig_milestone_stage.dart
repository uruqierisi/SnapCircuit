import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/features/celebrations/celebration_timeline.dart';
import 'package:snap_circuit/features/celebrations/sig_finale_halo.dart';
import 'package:snap_circuit/shared/signature/sig_button.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';

/// Copy of a full-screen milestone scene: the tag pill, the headline,
/// the world line, then below the art what opened, the progress and the
/// action.
typedef MilestoneCopy = ({
  String tag,
  String title,
  String subtitle,
  String opened,
  String detail,
  String progress,
  String action,
});

/// A full-screen milestone (Phase 18D): Sector Complete and World
/// Complete. Heading on top, the art stage between (with Ohmi on its
/// left foot), the details and the action at the bottom. The stage takes
/// whatever height is left, so long names and large text never push the
/// action off screen. [t] is the reveal; the action becomes usable once
/// it has played or was skipped.
class SigMilestoneStage extends StatelessWidget {
  const SigMilestoneStage({
    required this.copy,
    required this.painter,
    required this.t,
    required this.time,
    required this.act,
    required this.segments,
    required this.filled,
    required this.onContinue,
    this.tone,
    this.position,
    this.still = false,
    this.finale = false,
    super.key,
  });

  final MilestoneCopy copy;
  final CustomPainter painter;
  final double t;
  final double time;
  final OhmiAct act;

  /// Progress segments, [filled] of them lit (the last one fills with the
  /// reveal).
  final int segments;
  final int filled;
  final VoidCallback onContinue;
  final Color? tone;
  final String? position;
  final bool still;

  /// The campaign finale: a warmer backdrop and a gold halo behind the
  /// art (Phase 18E), so it reads above a World Complete.
  final bool finale;

  @override
  Widget build(BuildContext context) {
    const p = SignaturePalette.darkMode;
    final gold = tone ?? p.gold;
    final pad = MediaQuery.paddingOf(context);
    final enter = CelebrationTimeline.enter(t);
    final details = CelebrationTimeline.details(t);
    final buttons = CelebrationTimeline.buttons(t);
    return Material(
      color: p.backgroundTop,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.1),
            radius: 0.9,
            colors: [
              if (finale)
                Color.lerp(p.surface, gold, 0.16 * enter) ?? p.surface
              else
                p.surface,
              p.backgroundTop,
            ],
          ),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            Space.lg,
            pad.top + Space.md,
            Space.lg,
            pad.bottom + Space.md,
          ),
          child: Column(
            children: [
              Opacity(opacity: enter, child: _heading(p, gold)),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final ohmi = math.min(
                      120.0,
                      math.min(box.maxWidth * 0.3, box.maxHeight * 0.3),
                    );
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        if (finale)
                          Positioned.fill(
                            child: CustomPaint(
                              painter: SigFinaleHaloPainter(
                                gold: gold,
                                t: t,
                                time: time,
                                still: still,
                              ),
                            ),
                          ),
                        Positioned.fill(
                          child: ExcludeSemantics(
                            child: CustomPaint(painter: painter),
                          ),
                        ),
                        Positioned(
                          left: -Space.sm,
                          bottom: 0,
                          child: ExcludeSemantics(
                            child: Opacity(
                              opacity: enter,
                              child: SigOhmiActor(
                                act: act,
                                height: ohmi,
                                time: time,
                                look: const Offset(0.8, -0.4),
                                still: still,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Opacity(opacity: details, child: _details(p)),
              const SizedBox(height: Space.md),
              Opacity(
                opacity: buttons,
                child: IgnorePointer(
                  ignoring: !(t >= 1 || buttons >= 1),
                  child: SigButton(
                    palette: p,
                    label: copy.action,
                    colour: p.accent,
                    onPressed: onContinue,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heading(SignaturePalette p, Color gold) => Column(
    children: [
      if (position case final pos?)
        Text(pos, style: SigType.label.copyWith(color: p.textMuted)),
      const SizedBox(height: Space.xs),
      Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.xs,
        ),
        decoration: BoxDecoration(
          color: p.surface.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(SigRadii.chip),
          border: Border.all(color: gold, width: 1.5),
        ),
        child: Text(
          copy.tag,
          textAlign: TextAlign.center,
          style: SigType.label.copyWith(
            color: gold,
            letterSpacing: 2,
            fontSize: 15,
          ),
        ),
      ),
      const SizedBox(height: Space.sm),
      Semantics(
        header: true,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            copy.title,
            maxLines: 1,
            style: SigType.headline.copyWith(
              color: p.text,
              fontSize: 36,
              shadows: [
                Shadow(color: gold.withValues(alpha: 0.5), blurRadius: 16),
              ],
            ),
          ),
        ),
      ),
      Text(
        copy.subtitle,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: SigType.label.copyWith(color: p.energyOf(0), fontSize: 14),
      ),
    ],
  );

  Widget _details(SignaturePalette p) {
    final bar = CelebrationTimeline.bar(t);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            copy.opened,
            maxLines: 1,
            style: SigType.headline.copyWith(color: p.text, fontSize: 24),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          copy.detail,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: SigType.body.copyWith(color: p.text, fontSize: 15),
        ),
        const SizedBox(height: Space.sm),
        Text(
          copy.progress,
          textAlign: TextAlign.center,
          style: SigType.label.copyWith(color: p.textMuted, fontSize: 12),
        ),
        const SizedBox(height: Space.xs),
        Row(
          children: [
            for (var i = 0; i < segments; i++) ...[
              if (i > 0) const SizedBox(width: Space.xs),
              Expanded(
                child: _Segment(
                  fill: i < filled - 1
                      ? 1
                      : i == filled - 1
                      ? bar
                      : 0,
                  on: p.accent,
                  off: p.surfaceEdge,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.fill, required this.on, required this.off});

  final double fill;
  final Color on;
  final Color off;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(SigRadii.chip),
    child: SizedBox(
      height: 8,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: off),
          FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: fill.clamp(0.0, 1.0),
            child: ColoredBox(color: on),
          ),
        ],
      ),
    ),
  );
}
