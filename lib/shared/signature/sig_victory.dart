import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/shared/signature/sig_hud.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// Timeline of the victory panel, as fractions of [SigVictory.total].
abstract final class SigVictoryTimeline {
  static const Duration total = SigMotion.victory;
  static const double panelEnd = 0.13;
  static double starStart(int i) => 0.16 + i * 0.085;
  static const double starLength = 0.13;
  static const double coinStart = 0.5;
  static const double coinEnd = 0.8;
  static const double nextStart = 0.82;

  static double phase(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);
}

/// Level Complete: a panel rises over the lower board (which never moves),
/// three stars land above its edge, then devices, move stats and a coin
/// reward counting up as coins fly to the HUD; then Next Level, or DONE
/// on the campaign's last level ([isLast]).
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
    required this.time,
    this.onNext,
    this.onReplay,
    this.isLast = false,
    this.still = false,
    super.key,
  });

  final SignaturePalette palette;
  final bool isLast;

  /// Reduced motion: Ohmi holds still.
  final bool still;

  /// Height of Ohmi cheering behind the panel's top-left edge.
  static const double mascotHeight = 124;

  /// Sequence progress 0…1.
  final double t;
  final int level;
  final int stars;
  final int movesUsed;
  final int moveBudget;
  final List<SigGoal> goals;
  final int reward;
  final double time;
  final VoidCallback? onNext;
  final VoidCallback? onReplay;

  static const double panelHeight = 236;
  static const double starOverhang = 50;

  @override
  Widget build(BuildContext context) {
    final p = palette;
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
    return Transform.translate(
      offset: Offset(0, (1 - rise) * (panelHeight + starOverhang + inset)),
      child: SizedBox(
        height: panelHeight + starOverhang + inset,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Ohmi cheers from behind the panel (decorative).
            Positioned(
              left: 0,
              top: starOverhang - mascotHeight * 0.74,
              child: ExcludeSemantics(
                child: SigMascot(
                  height: mascotHeight,
                  pose: MascotPose.cheer,
                  still: still,
                ),
              ),
            ),
            Positioned.fill(
              top: starOverhang,
              child: _Panel(palette: p),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _Stars(palette: p, stars: stars, t: t),
            ),
            Positioned.fill(
              top: starOverhang + 44,
              child: Padding(
                padding: EdgeInsets.fromLTRB(18, 0, 18, 14 + inset),
                child: Column(
                  children: [
                    FittedBox(
                      child: Text(
                        level == 0
                            ? 'DAILY CHALLENGE COMPLETE'
                            : 'LEVEL $level COMPLETE',
                        style: SigType.headline.copyWith(
                          color: p.text,
                          fontSize: 32,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 56,
                      child: Row(
                        children: [
                          Expanded(
                            child: _Devices(
                              palette: p,
                              goals: goals,
                              time: time,
                            ),
                          ),
                          _Stat(
                            palette: p,
                            label: 'MOVES',
                            value: '$movesUsed / $moveBudget',
                          ),
                          const SizedBox(width: 16),
                          Opacity(
                            opacity: coins > 0 ? 1 : 0.25,
                            child: SigCoinCount(
                              palette: p,
                              amount: (reward * coins).round(),
                              prefix: '+',
                              size: 26,
                            ),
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
                          _ReplayButton(palette: p, onTap: onReplay),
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
  const _Panel({required this.palette});

  final SignaturePalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: p.gold, width: 3)),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: CustomPaint(painter: _Rays(p)),
    );
  }
}

/// Soft gold rays behind the stars: a single gradient, no particles.
class _Rays extends CustomPainter {
  _Rays(this.p);

  final SignaturePalette p;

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
    for (var i = 0; i < 12; i++) {
      final a = math.pi * (i + 0.5) / 12;
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(
          c.dx + math.cos(a - 0.06) * size.width,
          c.dy + math.sin(a - 0.06) * size.width,
        )
        ..lineTo(
          c.dx + math.cos(a + 0.06) * size.width,
          c.dy + math.sin(a + 0.06) * size.width,
        )
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = p.gold.withValues(alpha: p.dark ? 0.05 : 0.08),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Rays old) => old.p != p;
}

class _Stars extends StatelessWidget {
  const _Stars({required this.palette, required this.stars, required this.t});

  final SignaturePalette palette;
  final int stars;
  final double t;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$stars of 3 stars',
    excludeSemantics: true,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < 3; i++)
          Padding(
            padding: EdgeInsets.only(
              bottom: i == 1 ? 18 : 0,
              left: 4,
              right: 4,
            ),
            child: _Star(
              palette: palette,
              earned: i < stars,
              k: SigVictoryTimeline.phase(
                t,
                SigVictoryTimeline.starStart(i),
                SigVictoryTimeline.starStart(i) + SigVictoryTimeline.starLength,
              ),
              size: i == 1 ? 76 : 60,
            ),
          ),
      ],
    ),
  );
}

class _Star extends StatelessWidget {
  const _Star({
    required this.palette,
    required this.earned,
    required this.k,
    required this.size,
  });

  final SignaturePalette palette;
  final bool earned;
  final double k;
  final double size;

  @override
  Widget build(BuildContext context) {
    final pop = earned ? SigMotion.popCurve.transform(k) : 0.0;
    return Stack(
      alignment: Alignment.center,
      children: [
        SigArt(size: size, draw: (c) => SigIcons.star(c, palette, fill: 0)),
        if (earned && k > 0)
          Transform.rotate(
            angle: (1 - k) * -0.8,
            child: Transform.scale(
              scale: 0.3 + 0.7 * pop,
              child: SigArt(size: size, draw: (c) => SigIcons.star(c, palette)),
            ),
          ),
      ],
    );
  }
}

class _Devices extends StatelessWidget {
  const _Devices({
    required this.palette,
    required this.goals,
    required this.time,
  });

  final SignaturePalette palette;
  final List<SigGoal> goals;
  final double time;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final g in goals.take(6))
          SigDeviceView(
            palette: palette,
            size: goals.length > 4 ? 34 : 42,
            state: SigDeviceState(
              device: g.device,
              channel: g.channel,
              lit: 1,
              time: time,
              badge: false,
            ),
          ),
      ],
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.palette,
    required this.label,
    required this.value,
  });

  final SignaturePalette palette;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Text(label, style: SigType.label.copyWith(color: palette.textMuted)),
      Text(
        value,
        style: SigType.counter.copyWith(color: palette.text, fontSize: 24),
      ),
    ],
  );
}

class _ReplayButton extends StatelessWidget {
  const _ReplayButton({required this.palette, required this.onTap});

  final SignaturePalette palette;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: 'Replay',
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 58,
        height: 54,
        decoration: BoxDecoration(
          color: palette.surfaceHigh,
          borderRadius: BorderRadius.circular(SigRadii.button),
          border: Border.all(color: palette.surfaceEdge, width: 2),
        ),
        child: SigArt(size: 26, draw: (c) => SigIcons.replay(c, palette.text)),
      ),
    ),
  );
}
