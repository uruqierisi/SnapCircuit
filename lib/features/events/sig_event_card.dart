import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/events/sig_event_icons.dart';
import 'package:snap_circuit/features/events/sig_event_motion.dart';
import 'package:snap_circuit/game/events/event_definition.dart';
import 'package:snap_circuit/game/progression/player_events.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// "4 DAYS LEFT", "ENDS IN 5H 12M" or, in the grace period, "ENDED · OPEN
/// YOUR CRATES". [now] is local wall time; events end at local midnight.
String eventTimeLeft(EventView v, DateTime now) {
  if (v.ended) return 'ENDED · OPEN CRATES';
  if (v.daysLeft > 1) return '${v.daysLeft} DAYS LEFT';
  final midnight = DateTime(now.year, now.month, now.day + 1);
  final minutes = (midnight.difference(now).inSeconds / 60).ceil();
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return h > 0 ? 'ENDS IN ${h}H ${m}M' : 'ENDS IN ${m}M';
}

/// One power event (Phase 10, D-063): what it counts, the progress, the
/// time left and its Energy Crates. The same card shows the reactor and
/// every challenge, so new event types need no new screen.
class SigEventCard extends StatelessWidget {
  const SigEventCard({
    required this.palette,
    required this.view,
    required this.timeLeft,
    required this.onCrate,
    super.key,
  });

  final SignaturePalette palette;
  final EventView view;
  final String timeLeft;

  /// Called with a milestone index whose crate is ready to open.
  final ValueChanged<int> onCrate;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final t = view.template;
    final target = t.finalTarget;
    final reactor = t.metric == EventMetric.reactorCharge;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p.surface, p.backgroundTop],
        ),
        borderRadius: BorderRadius.circular(SigRadii.panel),
        border: Border.all(
          color: view.claimable.isEmpty ? p.surfaceEdge : p.accent,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: view.claimable.isEmpty
                ? p.shadow
                : p.accent.withValues(alpha: 0.35),
            blurRadius: view.claimable.isEmpty ? 8 : 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SigArt(
                size: reactor ? 56 : 44,
                draw: (c) => reactor
                    ? SigEventIcons.reactor(c, p, fill: view.value / target)
                    : SigEventIcons.metric(c, p, t.metric),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.title,
                      style: SigType.label.copyWith(
                        color: p.text,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.goal,
                      style: SigType.body.copyWith(color: p.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                reactor
                    ? 'CHARGE ${view.value} / $target'
                    : '${view.value} / $target',
                style: SigType.label.copyWith(color: p.text, fontSize: 12),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  timeLeft,
                  textAlign: TextAlign.end,
                  style: SigType.label.copyWith(
                    color: view.ended ? p.danger : p.textMuted,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _Track(palette: p, view: view, onCrate: onCrate),
        ],
      ),
    );
  }
}

/// The progress bar with a crate standing on each milestone.
class _Track extends StatelessWidget {
  const _Track({
    required this.palette,
    required this.view,
    required this.onCrate,
  });

  final SignaturePalette palette;
  final EventView view;
  final ValueChanged<int> onCrate;

  static const double crate = 40;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final milestones = view.template.milestones;
    final target = view.template.finalTarget;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth - crate;
        return SizedBox(
          height: crate + 34,
          child: Stack(
            children: [
              Positioned(
                left: crate / 2,
                right: crate / 2,
                top: crate / 2 - 5,
                child: _Bar(palette: p, k: view.value / target),
              ),
              for (var i = 0; i < milestones.length; i++)
                Positioned(
                  left: w * milestones[i].target / target,
                  top: 0,
                  child: _CrateStop(
                    palette: p,
                    milestone: milestones[i],
                    reached: view.reached(i),
                    opened: view.claimed.contains(i),
                    onTap: () => onCrate(i),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.palette, required this.k});

  final SignaturePalette palette;
  final double k;

  @override
  Widget build(BuildContext context) => Container(
    height: 10,
    decoration: BoxDecoration(
      color: palette.surfaceEdge,
      borderRadius: BorderRadius.circular(5),
    ),
    alignment: Alignment.centerLeft,
    child: Stack(
      fit: StackFit.expand,
      children: [
        FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: k.clamp(0.0, 1.0),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              gradient: LinearGradient(
                colors: [palette.accent, palette.energyOf(0)],
              ),
            ),
          ),
        ),
        if (k > 0 && k < 1)
          SigEventPulse(
            builder: (_, t) =>
                CustomPaint(painter: SigBarShimmer(palette, t, k)),
          ),
      ],
    ),
  );
}

class _CrateStop extends StatelessWidget {
  const _CrateStop({
    required this.palette,
    required this.milestone,
    required this.reached,
    required this.opened,
    required this.onTap,
  });

  final SignaturePalette palette;
  final EventMilestone milestone;
  final bool reached;
  final bool opened;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final ready = reached && !opened;
    final state = opened
        ? 'opened'
        : ready
        ? 'ready to open'
        : 'locked';
    return Semantics(
      button: ready,
      label: 'Energy crate at ${milestone.target}, $state',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: ready ? onTap : null,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: _Track.crate,
          child: Column(
            children: [
              Opacity(
                opacity: reached ? 1 : 0.55,
                child: ready
                    ? SigEventPulse(
                        builder: (_, t) {
                          final b = crateBob(t);
                          return Transform.translate(
                            offset: Offset(0, b.dy),
                            child: Transform.scale(
                              scale: 1 + 0.06 * b.glow,
                              child: _art(p),
                            ),
                          );
                        },
                      )
                    : _art(p),
              ),
              const SizedBox(height: 2),
              Text(
                ready ? 'OPEN' : '${milestone.target}',
                style: SigType.label.copyWith(
                  color: ready ? p.accent : p.textMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _art(SignaturePalette p) => SigArt(
    size: _Track.crate,
    draw: (c) => SigEventIcons.crate(
      c,
      p,
      milestone.crate.tier,
      opened: opened,
      ready: reached && !opened,
    ),
  );
}
