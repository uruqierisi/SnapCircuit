import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/feel/signature_moment.dart';
import 'package:snap_circuit/game/progression/overcharge_state.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/l10n/moment_text.dart';
import 'package:snap_circuit/shared/signature/booster_label.dart';
import 'package:snap_circuit/shared/signature/sig_booster_art.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';
import 'package:snap_circuit/shared/signature/sig_victory_world.dart';

/// When the moment and the streak meter play on the victory timeline
/// (fractions of the sequence, brief §10.1 steps 7 and 9).
abstract final class SigMomentTimeline {
  /// The primary achievement, right after the last star lands.
  static const double momentStart = 0.4;
  static const double momentLength = 0.12;

  /// The streak meter fills after the coins land.
  static const double streakStart = 0.78;
  static const double streakLength = 0.16;
}

/// The sound of a moment as it appears.
SigSound momentSound(SignatureMoment m) => switch (m) {
  SignatureMoment.perfect => SigSound.momentPerfect,
  SignatureMoment.overcharged => SigSound.momentOvercharged,
  SignatureMoment.clutch ||
  SignatureMoment.powerSurge ||
  SignatureMoment.brilliant ||
  SignatureMoment.onFire ||
  SignatureMoment.cleanCircuit => SigSound.momentAccent,
};

/// The accent colour of a moment (a material hue, never a channel).
Color momentColour(SignatureMoment m, SignaturePalette p) => switch (m) {
  SignatureMoment.overcharged => p.materials[2],
  SignatureMoment.perfect || SignatureMoment.brilliant => p.gold,
  SignatureMoment.clutch => p.materials[1],
  SignatureMoment.powerSurge => p.materials[0],
  SignatureMoment.onFire => p.materials[5],
  SignatureMoment.cleanCircuit => p.materials[3],
};

/// How a headline achievement restyles the victory (brief §10.2): the
/// panel rim and Ohmi's halo take its colour and Ohmi reacts with its
/// emote. Only PERFECT, CLUTCH and OVERCHARGED are variants; every other
/// win keeps its difficulty's look, so effects never stack.
typedef VictoryVariant = ({Color accent, MascotEmote emote});

VictoryVariant? victoryVariant(
  MomentPick? pick,
  SignaturePalette p, {
  bool milestone = false,
}) => switch (pick?.primary) {
  SignatureMoment.perfect => (accent: p.gold, emote: MascotEmote.starstruck),
  SignatureMoment.overcharged => (
    accent: p.materials[2],
    emote: MascotEmote.starstruck,
  ),
  // Relief first: Ohmi is surprised it worked out.
  SignatureMoment.clutch => (
    accent: p.materials[1],
    emote: MascotEmote.surprised,
  ),
  // A Living World milestone with no other headline (§10.2).
  null when milestone => (accent: p.accent, emote: MascotEmote.proud),
  _ => null,
};

/// The achievement of a victory (one primary, short supporting details)
/// and the OVERCHARGE meter, between the solved board and the panel. It
/// never takes input and never covers the panel's buttons.
class SigVictoryMoment extends StatelessWidget {
  const SigVictoryMoment({
    required this.palette,
    required this.t,
    required this.pick,
    required this.streak,
    required this.before,
    this.grant,
    this.capped,
    this.world,
    this.showStreak = true,
    this.preview,
    this.still = false,
    super.key,
  });

  final SignaturePalette palette;
  final double t;
  final MomentPick pick;

  /// A Living World milestone this win reached, if any.
  final WorldStep? world;

  /// The streak after this win, and its stage before it (for the fill).
  final OverchargeState streak;
  final int before;
  final BoosterType? grant;
  final BoosterType? capped;
  final bool still;

  /// Whether the OVERCHARGE meter is introduced yet (from level 6).
  final bool showStreak;

  /// A one-line look ahead (the next energy identity), if any.
  final String? preview;

  double _k(double from, double length) =>
      still ? 1 : ((t - from) / length).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final primary = pick.primary;
    final details = [for (final m in pick.secondary) MomentText.title(m)]
        .join('  ·  ');
    final appear = _k(
      SigMomentTimeline.momentStart,
      SigMomentTimeline.momentLength,
    );
    final fill = _k(
      SigMomentTimeline.streakStart,
      SigMomentTimeline.streakLength,
    );
    final detailsText = details.isEmpty
        ? null
        : Opacity(
            opacity: appear,
            child: Text(
              details,
              textAlign: TextAlign.center,
              style: SigType.label.copyWith(color: p.textMuted),
            ),
          );
    final below = [
      if (primary != null) ?detailsText,
      if (world case final step?)
        SigVictoryWorld(
          palette: p,
          step: step,
          k: _k(SigVictoryWorld.start, SigVictoryWorld.length),
        ),
      if (preview case final line?)
        Opacity(
          opacity: appear,
          child: Text(
            line,
            textAlign: TextAlign.center,
            style: SigType.label.copyWith(color: p.accent),
          ),
        ),
      if (showStreak && (streak.streak > 0 || before > 0))
        SigOverchargeMeter(
          palette: p,
          stage: streak.stage,
          before: before,
          fill: fill,
          grant: grant,
          capped: capped,
        ),
    ];
    return IgnorePointer(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (primary != null)
            _Banner(p: p, moment: primary, k: appear)
          else if (detailsText != null)
            _Plate(p: p, k: appear, children: [detailsText]),
          if (below.isNotEmpty) ...[
            const SizedBox(height: Space.xs),
            _Plate(p: p, k: appear, children: below),
          ],
        ],
      ),
    );
  }
}

/// A quiet backing behind the moment's smaller lines, so they stay
/// readable over a busy board and its devices (Phase 18F runtime check).
class _Plate extends StatelessWidget {
  const _Plate({required this.p, required this.k, required this.children});

  final SignaturePalette p;
  final double k;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.md,
        vertical: Space.xs,
      ),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.9 * k),
        borderRadius: BorderRadius.circular(SigRadii.chip),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: Space.xs,
        children: children,
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.p, required this.moment, required this.k});

  final SignaturePalette p;
  final SignatureMoment moment;
  final double k;

  @override
  Widget build(BuildContext context) {
    final colour = momentColour(moment, p);
    // A short scale-in with a light overshoot; no bounce loops.
    final scale = 0.86 + 0.14 * SigMotion.popCurve.transform(k);
    return Opacity(
      opacity: k,
      child: Transform.scale(
        scale: scale,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.lg,
            vertical: Space.xs + Space.xxs,
          ),
          decoration: BoxDecoration(
            color: p.surfaceHigh,
            borderRadius: BorderRadius.circular(SigRadii.chip),
            border: Border.all(color: colour, width: 2),
            boxShadow: [
              BoxShadow(
                color: colour.withValues(alpha: 0.45 * k),
                blurRadius: 18,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                MomentText.title(moment),
                style: SigType.title.copyWith(color: p.text),
              ),
              Text(
                MomentText.detail(moment),
                style: SigType.label.copyWith(color: p.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The five-stage OVERCHARGE energy indicator (brief §11): compact, five
/// cells that light from stage [before] to [stage] as [fill] runs, with
/// the stage name and the booster this win earned (or a cap note).
class SigOverchargeMeter extends StatelessWidget {
  const SigOverchargeMeter({
    required this.palette,
    required this.stage,
    this.before,
    this.fill = 1,
    this.grant,
    this.capped,
    this.compact = false,
    super.key,
  });

  final SignaturePalette palette;
  final int stage;
  final int? before;
  final double fill;
  final BoosterType? grant;
  final BoosterType? capped;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final from = before ?? stage;
    // A new cycle (6th win) restarts at one: fill from empty.
    final start = stage < from ? 0 : from;
    final shown = start + (stage - start) * fill;
    final grantShown = fill >= 1 ? grant : null;
    final label = stage == 0
        ? MomentText.streak()
        : '${MomentText.streak()} · ${MomentText.stage(stage)}';
    return Semantics(
      label: '$label, stage $stage of ${OverchargeState.stages}',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            size: Size(compact ? 64 : 92, compact ? 12 : 16),
            painter: _CellsPainter(p, shown),
          ),
          const SizedBox(width: Space.sm),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: SigType.label.copyWith(
                color: stage == OverchargeState.stages ? p.text : p.textMuted,
              ),
            ),
          ),
          if (grantShown != null) ...[
            const SizedBox(width: Space.sm),
            SigArt(
              size: 20,
              semantics: '${MomentText.granted()} ${grantShown.label}',
              look: SigBoosterArt.look(p, grantShown),
              draw: (c) => SigBoosterArt.paint(c, p, grantShown),
            ),
            Text(
              MomentText.granted(),
              style: SigType.label.copyWith(color: p.text),
            ),
          ] else if (fill >= 1 && capped != null) ...[
            const SizedBox(width: Space.sm),
            Flexible(
              child: Text(
                MomentText.capped(),
                overflow: TextOverflow.ellipsis,
                style: SigType.label.copyWith(color: p.textMuted),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CellsPainter extends CustomPainter {
  _CellsPainter(this.p, this.shown);

  final SignaturePalette p;

  /// Lit cells, fractional while filling.
  final double shown;

  @override
  void paint(Canvas canvas, Size size) {
    const n = OverchargeState.stages;
    final gap = size.height * 0.25;
    final w = (size.width - gap * (n - 1)) / n;
    final full = shown >= n - 0.001;
    for (var i = 0; i < n; i++) {
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(i * (w + gap), 0, w, size.height),
        Radius.circular(size.height * 0.3),
      );
      canvas.drawRRect(r, Paint()..color = p.slot);
      final lit = (shown - i).clamp(0.0, 1.0);
      if (lit <= 0) continue;
      // Each stage burns hotter: blue, cyan-violet, up to white-violet.
      final colour =
          Color.lerp(p.materials[0], p.materials[2], i / (n - 1)) ??
          p.materials[0];
      canvas.drawRRect(
        r,
        Paint()..color = colour.withValues(alpha: 0.35 + 0.65 * lit),
      );
      if (full) {
        canvas.drawRRect(
          r.inflate(size.height * 0.15),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1, size.height * 0.1)
            ..color = p.core.withValues(alpha: 0.6),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CellsPainter old) => old.shown != shown || old.p != p;
}
