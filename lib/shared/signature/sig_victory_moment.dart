import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/feel/signature_moment.dart';
import 'package:snap_circuit/game/progression/overcharge_state.dart';
import 'package:snap_circuit/shared/l10n/moment_text.dart';
import 'package:snap_circuit/shared/signature/booster_label.dart';
import 'package:snap_circuit/shared/signature/sig_booster_art.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_overcharge_meter.dart';
import 'package:snap_circuit/shared/signature/sig_victory_moment_style.dart';
import 'package:snap_circuit/shared/signature/sig_victory_world.dart';

export 'package:snap_circuit/shared/signature/sig_victory_moment_style.dart';

/// The achievement of a victory (Phase 18F.1 §9): ONE headline (a world
/// milestone first, else the primary moment), the other achievements as
/// small icons, the OVERCHARGE reward inside the headline, and one quiet
/// row (the meter, the energy preview). It sits in a band the board lift
/// keeps free ([band]), so it never covers a tile or a device; it never
/// takes input.
class SigVictoryMoment extends StatelessWidget {
  const SigVictoryMoment({
    required this.palette,
    required this.t,
    required this.pick,
    required this.streak,
    required this.before,
    this.grant,
    this.capped,
    this.owned,
    this.world,
    this.showStreak = true,
    this.preview,
    this.still = false,
    super.key,
  });

  /// Height kept free between the board and the victory panel while a
  /// moment shows (headline, icon row and the quiet row).
  static const double band = 104;

  final SignaturePalette palette;
  final double t;
  final MomentPick pick;

  /// A Living World milestone this win reached, if any.
  final WorldStep? world;

  /// The streak after this win, and its stage before it (for the fill).
  final OverchargeState streak;
  final int before;

  /// The booster this win earned (OVERCHARGE, Option B), the one today's
  /// cap withheld, and how many of it the player owns now.
  final BoosterType? grant;
  final BoosterType? capped;
  final int? owned;
  final bool still;

  /// Whether the OVERCHARGE meter is introduced yet (from level 6).
  final bool showStreak;

  /// A one-line look ahead (the next energy identity), if any.
  final String? preview;

  /// Whether anything shows: the board lift reserves [band] only then.
  static bool visible({
    required MomentPick pick,
    required bool showStreak,
    required int streak,
    required int before,
    WorldStep? world,
    String? preview,
  }) =>
      world != null ||
      pick.primary != null ||
      meterShows(showStreak: showStreak, streak: streak, before: before) ||
      preview != null;

  /// The meter shows once introduced and while a streak runs or just broke.
  static bool meterShows({
    required bool showStreak,
    required int streak,
    required int before,
  }) => showStreak && (streak > 0 || before > 0);

  bool get _meter =>
      meterShows(showStreak: showStreak, streak: streak.streak, before: before);

  double _k(double from, double length) =>
      still ? 1 : ((t - from) / length).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final step = world;
    final primary = pick.primary;
    final appear = step != null
        ? _k(SigVictoryWorld.start, SigVictoryWorld.length)
        : _k(SigMomentTimeline.momentStart, SigMomentTimeline.momentLength);
    final fill = _k(
      SigMomentTimeline.streakStart,
      SigMomentTimeline.streakLength,
    );
    // Icons: every other achievement, never CLEAN CIRCUIT (too common).
    final icons = [
      for (final m in step != null ? pick.all : pick.secondary)
        if (m != SignatureMoment.cleanCircuit) m,
    ];
    final headline = step != null
        ? _Banner(
            p: p,
            k: appear,
            accent: p.accent,
            title: step.reached.title,
            detail: SigVictoryWorld.nextLine(step.power),
            leading: Image.asset(ArtAssets.island, width: 28, height: 28),
            icons: icons,
            reward: _reward(p, fill),
          )
        : primary == null
        ? null
        : _Banner(
            p: p,
            k: appear,
            accent: momentColour(primary, p),
            title: MomentText.title(primary),
            detail: MomentText.detail(primary),
            icons: icons,
            reward: _reward(p, fill),
          );
    final named = primary == SignatureMoment.overcharged && step == null;
    final quiet = [
      if (_meter)
        SigOverchargeMeter(
          palette: p,
          stage: streak.stage,
          before: before,
          fill: fill,
          compact: true,
          labelled: !named,
        ),
      if (preview case final line?)
        Text(
          line,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: SigType.label.copyWith(color: p.accent),
        ),
    ];
    return IgnorePointer(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ?headline,
          if (quiet.isNotEmpty) ...[
            const SizedBox(height: Space.xs),
            // Fades in with the headline, never ahead of the board lift
            // (review pass 2: it showed over the bottom row for a frame).
            Opacity(
              opacity: appear,
              child: _Plate(p: p, children: quiet),
            ),
          ],
        ],
      ),
    );
  }

  /// The OVERCHARGE reward line: the Hint lands in the inventory as the
  /// meter completes. Without a grant, a cap note only if one was
  /// withheld; nothing is ever promised that was not earned.
  Widget? _reward(SignaturePalette p, double fill) {
    final land = still ? 1.0 : ((fill - 0.5) / 0.5).clamp(0.0, 1.0);
    if (grant case final b?) {
      return Opacity(
        opacity: land,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Transform.scale(
              scale: 1.5 - 0.5 * SigMotion.outCurve.transform(land),
              child: SigArt(
                size: 22,
                semantics: MomentText.reward(b.label),
                look: SigBoosterArt.look(p, b),
                draw: (c) => SigBoosterArt.paint(c, p, b),
              ),
            ),
            const SizedBox(width: Space.xs),
            Text(
              MomentText.reward(b.label),
              style: SigType.label.copyWith(color: p.text),
            ),
            if (owned case final n?)
              Text(
                '  ·  ${MomentText.owned(n)}',
                style: SigType.label.copyWith(color: p.textMuted),
              ),
          ],
        ),
      );
    }
    if (capped case final b?) {
      return Opacity(
        opacity: land,
        child: Text(
          MomentText.capped(b.label),
          style: SigType.label.copyWith(color: p.textMuted),
        ),
      );
    }
    return null;
  }
}

/// A quiet backing behind the subordinate row, so it stays readable.
class _Plate extends StatelessWidget {
  const _Plate({required this.p, required this.children});

  final SignaturePalette p;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.md,
        vertical: Space.xxs + 1,
      ),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(SigRadii.chip),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: Space.xxs,
        children: children,
      ),
    );
  }
}

/// The headline: title, one detail line, the other achievements as small
/// icons and the reward line, in one accented card.
class _Banner extends StatelessWidget {
  const _Banner({
    required this.p,
    required this.k,
    required this.accent,
    required this.title,
    required this.detail,
    required this.icons,
    this.leading,
    this.reward,
  });

  final SignaturePalette p;
  final double k;
  final Color accent;
  final String title;
  final String detail;
  final List<SignatureMoment> icons;
  final Widget? leading;
  final Widget? reward;

  @override
  Widget build(BuildContext context) {
    // A short scale-in with a light overshoot; no bounce loops.
    final scale = 0.86 + 0.14 * SigMotion.popCurve.transform(k);
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            title,
            maxLines: 1,
            style: SigType.title.copyWith(color: p.text),
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            detail,
            maxLines: 1,
            style: SigType.label.copyWith(color: p.textMuted),
          ),
        ),
      ],
    );
    return Opacity(
      opacity: k,
      child: Transform.scale(
        scale: scale,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.lg,
            vertical: Space.xs,
          ),
          decoration: BoxDecoration(
            color: p.surfaceHigh,
            borderRadius: BorderRadius.circular(SigRadii.chip),
            border: Border.all(color: accent, width: 2),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.45 * k),
                blurRadius: 18,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: Space.xxs,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (leading case final w?) ...[
                    w,
                    const SizedBox(width: Space.sm),
                  ],
                  Flexible(child: text),
                  for (final m in icons) ...[
                    const SizedBox(width: Space.xs),
                    _MomentIcon(p: p, moment: m),
                  ],
                ],
              ),
              ?reward,
            ],
          ),
        ),
      ),
    );
  }
}

/// A secondary achievement: a small disc in its colour with a star
/// (PERFECT, BRILLIANT) or a bolt; its name is the semantics label.
class _MomentIcon extends StatelessWidget {
  const _MomentIcon({required this.p, required this.moment});

  final SignaturePalette p;
  final SignatureMoment moment;

  @override
  Widget build(BuildContext context) {
    final colour = momentColour(moment, p);
    final star =
        moment == SignatureMoment.perfect ||
        moment == SignatureMoment.brilliant;
    return SigArt(
      size: 22,
      semantics: MomentText.title(moment),
      look: (moment, p),
      draw: (c) {
        c.drawCircle(Offset.zero, 1, Paint()..color = colour);
        c.drawPath(
          star ? SigInk.star(0.62, 0.27) : SigIcons.bolt(0.62),
          Paint()..color = p.onAccent,
        );
      },
    );
  }
}
