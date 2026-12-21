import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/shared/signature/sig_hud.dart';
import 'package:snap_circuit/shared/signature/sig_still.dart';
import 'package:snap_circuit/shared/signature/sig_victory_aura.dart';
import 'package:snap_circuit/shared/signature/sig_victory_header.dart';
import 'package:snap_circuit/shared/signature/sig_victory_moment.dart';
import 'package:snap_circuit/shared/signature/sig_victory_ohmi.dart';
import 'package:snap_circuit/shared/signature/sig_victory_parts.dart';
import 'package:snap_circuit/shared/signature/sig_victory_reward.dart';
import 'package:snap_circuit/shared/signature/sig_victory_style.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// Timeline of the victory panel, as fractions of [SigVictory.total].
abstract final class SigVictoryTimeline {
  static const Duration total = SigMotion.victory;
  static const double panelEnd = 0.13;
  static double starStart(int i) => 0.16 + i * 0.085;
  static const double starLength = 0.13;

  /// The moment star [i] lands (its chime and its impact).
  static double starLands(int i) => starStart(i) + starLength * 0.6;

  /// Length of a star's impact (shock ring and sparks).
  static const double impactLength = 0.1;

  /// Length of the Super Hard overcharge after the last earned star.
  static const double surgeLength = 0.22;

  /// Impact progress 0…1 of star [i] at [t]; 0 when not playing.
  static double impact(double t, int i) {
    final k = phase(t, starLands(i), starLands(i) + impactLength);
    return k >= 1 ? 0 : k;
  }

  /// Super Hard overcharge progress 0…1 at [t] for [stars] earned stars;
  /// 0 for other prestiges, without stars, or when not playing.
  static double surge(double t, int stars, LevelPrestige prestige) {
    if (prestige != LevelPrestige.superHard || stars <= 0) return 0;
    final from = starLands(stars.clamp(1, 3) - 1) + 0.02;
    final k = phase(t, from, from + surgeLength);
    return k >= 1 ? 0 : k;
  }

  static const double coinStart = 0.5;
  static const double coinEnd = 0.8;
  static const double nextStart = 0.82;

  static double phase(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);
}

/// Level Complete (Phase 18.11): a panel rises over the lower board with
/// the level's prestige look (Normal blue, Hard orange and gold, Super
/// Hard violet and crimson) or a headline [variant]. Stars land above its
/// edge, the title sits on a ribbon, Ohmi celebrates, energy runs along
/// the rim, the reward counts up as coins fly to the HUD; then Next
/// Level, or DONE on the campaign's last level ([isLast]).
class SigVictory extends StatelessWidget {
  const SigVictory({
    required this.palette,
    required this.t,
    required this.level,
    required this.stars,
    required this.movesUsed,
    required this.moveBudget,
    required this.goals,
    required this.reward,
    this.newBest = false,
    required this.time,
    this.prestige = LevelPrestige.normal,
    this.variant,
    this.onNext,
    this.onReplay,
    this.isLast = false,
    this.still = false,
    super.key,
  });

  final SignaturePalette palette;
  final bool isLast;

  /// Reduced motion: Ohmi holds still and the rim energy stays steady.
  final bool still;

  /// How the win is presented, from the level's shipped difficulty.
  final LevelPrestige prestige;

  /// A headline achievement's accent (PERFECT, CLUTCH, OVERCHARGED).
  final VictoryVariant? variant;

  /// Height of Ohmi cheering behind the panel's top-left edge.
  static const double mascotHeight = 124;

  /// Ohmi's resting top, below the stars' top by its largest hop, so its
  /// whole animation envelope stays inside the area the board is lifted
  /// clear of (Phase 18B: Ohmi never covers a tile, device or source).
  static const double mascotTop = mascotHeight * SigVictoryOhmi.travel;

  /// Sequence progress 0…1.
  final double t;
  final int level;
  final int stars;
  final int movesUsed;
  final int moveBudget;
  final List<SigGoal> goals;
  final int reward;

  /// A replay that beat the level's previous best stars.
  final bool newBest;

  /// Seconds, for the devices' and the rim's animation.
  final double time;
  final VoidCallback? onNext;
  final VoidCallback? onReplay;

  static const double panelHeight = 272;
  static const double starOverhang = 56;
  static const double _ribbonWidth = 250;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final tone = prestige.tone;
    final inset = MediaQuery.paddingOf(context).bottom;
    final rise = SigMotion.outCurve.transform(
      SigVictoryTimeline.phase(t, 0, SigVictoryTimeline.panelEnd),
    );
    final coins = SigVictoryTimeline.phase(
      t,
      SigVictoryTimeline.coinStart,
      SigVictoryTimeline.coinEnd,
    );
    final next = SigVictoryTimeline.phase(t, SigVictoryTimeline.nextStart, 1);
    const ribbonTop = starOverhang + 26;
    final ribbonHeight = SigVictoryRibbon.heightFor(_ribbonWidth);
    final caption = prestige.caption(level);
    return Transform.translate(
      offset: Offset(0, (1 - rise) * (panelHeight + starOverhang + inset)),
      child: SizedBox(
        height: panelHeight + starOverhang + inset,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              top: mascotTop,
              child: ExcludeSemantics(
                child: SigVictoryOhmi(
                  prestige: prestige,
                  variant: variant,
                  time: time,
                  still: still,
                  arrive: rise,
                ),
              ),
            ),
            Positioned.fill(
              top: starOverhang,
              child: SigStill(
                child: _Panel(
                  palette: p,
                  prestige: prestige,
                  accent: variant?.accent,
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: SigVictoryAura(
                      tone: tone,
                      rimY: starOverhang,
                      time: time,
                      arcs: prestige.arcs,
                      embers: prestige.index * 6,
                      fade: rise,
                      still: still,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: ribbonTop,
              left: 0,
              right: 0,
              child: Center(
                child: SigVictoryRibbon(
                  art: prestige.ribbonArt,
                  title: prestige.title(level),
                  width: _ribbonWidth,
                ),
              ),
            ),
            if (caption != null)
              Positioned(
                top: ribbonTop + ribbonHeight * 0.72,
                left: 0,
                right: 0,
                child: Text(
                  caption,
                  textAlign: TextAlign.center,
                  style: SigType.label.copyWith(
                    color: p.textMuted,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SigVictoryStars(
                palette: p,
                tone: tone,
                stars: stars,
                time: time,
                twinkle: prestige == LevelPrestige.superHard,
                still: still,
                prestige: prestige,
                impacts: still
                    ? const [0, 0, 0]
                    : [
                        for (var i = 0; i < 3; i++)
                          i < stars ? SigVictoryTimeline.impact(t, i) : 0.0,
                      ],
                surge: still ? 0 : SigVictoryTimeline.surge(t, stars, prestige),
                progress: [
                  for (var i = 0; i < 3; i++)
                    SigVictoryTimeline.phase(
                      t,
                      SigVictoryTimeline.starStart(i),
                      SigVictoryTimeline.starStart(i) +
                          SigVictoryTimeline.starLength,
                    ),
                ],
              ),
            ),
            Positioned.fill(
              top: ribbonTop + ribbonHeight + 2,
              child: Padding(
                padding: EdgeInsets.fromLTRB(18, 0, 18, 14 + inset),
                child: Column(
                  children: [
                    SizedBox(
                      height: 54,
                      child: Row(
                        children: [
                          Expanded(
                            child: SigVictoryDevices(
                              palette: p,
                              goals: goals,
                              time: time,
                            ),
                          ),
                          SigVictoryStat(
                            palette: p,
                            label: 'MOVES',
                            value: '$movesUsed / $moveBudget',
                          ),
                          const SizedBox(width: 12),
                          // A replay paid nothing: no "+0", the stars
                          // speak instead (brief §10.4).
                          if (reward > 0)
                            SigVictoryReward(
                              palette: p,
                              tone: tone,
                              amount: reward,
                              k: coins,
                            )
                          else
                            SigVictoryStat(
                              palette: p,
                              label: newBest ? 'NEW BEST' : 'STARS',
                              value: '$stars / 3',
                            ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    // NEXT is full colour and live from the moment the panel
                    // rises (tapping it skips the celebration); when the
                    // sequence completes it pops once to draw the eye.
                    Transform.scale(
                      scale: 1 + 0.05 * math.sin(math.pi * next),
                      child: Row(
                        children: [
                          SigReplayButton(palette: p, onTap: onReplay),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SigButton(
                              palette: p,
                              label: level == 0 || isLast
                                  ? 'DONE'
                                  : 'NEXT LEVEL',
                              onPressed: onNext ?? () {},
                              colour: p.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.palette, required this.prestige, this.accent});

  final SignaturePalette palette;
  final LevelPrestige prestige;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final tone = prestige.tone;
    final tint = (p.dark ? 0.08 : 0.04) * (prestige.index + 1);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Color.lerp(p.surface, tone.deep, tint) ?? p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: accent ?? tone.bright, width: prestige.rim),
        ),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
          BoxShadow(
            color: tone.bright.withValues(alpha: 0.18 + 0.1 * prestige.index),
            blurRadius: 18,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: CustomPaint(painter: _Rays(tone.bright, prestige.rays, p.dark)),
    );
  }
}

/// Soft rays of the prestige colour behind the stars.
class _Rays extends CustomPainter {
  _Rays(this.colour, this.count, this.dark);

  final Color colour;
  final int count;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, 0);
    canvas
      ..save()
      ..clipRRect(
        RRect.fromRectAndCorners(
          Offset.zero & size,
          topLeft: const Radius.circular(28),
          topRight: const Radius.circular(28),
        ),
      );
    final paint = Paint()..color = colour.withValues(alpha: dark ? 0.07 : 0.1);
    for (var i = 0; i < count; i++) {
      final a = math.pi * (i + 0.5) / count;
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(
          c.dx + math.cos(a - 0.05) * size.width,
          c.dy + math.sin(a - 0.05) * size.width,
        )
        ..lineTo(
          c.dx + math.cos(a + 0.05) * size.width,
          c.dy + math.sin(a + 0.05) * size.width,
        )
        ..close();
      canvas.drawPath(path, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Rays old) =>
      old.colour != colour || old.count != count || old.dark != dark;
}
