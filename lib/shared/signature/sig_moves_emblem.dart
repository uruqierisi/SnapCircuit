import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_moves.dart';

/// The moves counter: a big number in a charge ring that drains as moves
/// are spent. Low, critical and zero add a label and a glyph, not only a
/// colour; critical also pulses.
class SigMovesEmblem extends StatelessWidget {
  const SigMovesEmblem({
    required this.palette,
    required this.left,
    required this.budget,
    this.time = 0,
    this.charge = 0,
    this.gained = 0,
    super.key,
  });

  /// 0…1…0 while recovered moves arrive (Phase 18C Part 2): the ring
  /// flares and "+[gained]" rises beside the number.
  final double charge;
  final int gained;

  /// Moves left from which each spent move rolls a warning ring.
  static const int countdown = 3;

  final SignaturePalette palette;
  final int left;
  final int budget;
  final double time;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final level = SigMovesLevel.of(left, budget);
    final colour = switch (level) {
      SigMovesLevel.normal => p.accent,
      SigMovesLevel.low => p.warning,
      SigMovesLevel.critical || SigMovesLevel.zero => p.danger,
    };
    // The last move breathes gently; no continuous flashing (Phase 18D).
    final pulse =
        (level == SigMovesLevel.critical
            ? 1 + 0.025 * math.sin(time * 4)
            : 1.0) +
        0.18 * charge;
    return Semantics(
      label:
          '$left moves left${level.warns ? ', ${level.label.toLowerCase()}' : ''}',
      excludeSemantics: true,
      child: SizedBox(
        width: 132,
        height: 76,
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                if (charge > 0)
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: p
                                .energyOf(0)
                                .withValues(alpha: 0.55 * charge),
                            blurRadius: 22,
                            spreadRadius: 4 * charge,
                          ),
                        ],
                      ),
                    ),
                  ),
                // Three, two, one: one ring rolls out each time a move
                // is spent, then the counter is calm again.
                if (left > 0 && left <= countdown)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: TweenAnimationBuilder<double>(
                        key: ValueKey('countdown$left'),
                        tween: Tween(begin: 0, end: 1),
                        duration: SigMotion.countdownPulse,
                        builder: (context, k, _) => k >= 1
                            ? const SizedBox.shrink()
                            : CustomPaint(painter: _Countdown(colour, k)),
                      ),
                    ),
                  ),
                SizedBox.square(
                  dimension: 72,
                  child: CustomPaint(
                    painter: _ChargeRing(
                      p,
                      colour,
                      budget <= 0 ? 0 : left / budget,
                    ),
                    child: Center(
                      child: Transform.scale(
                        scale: pulse,
                        child: AnimatedSwitcher(
                          duration: SigMotion.press * 2,
                          transitionBuilder: (child, anim) => ScaleTransition(
                            scale: Tween(begin: 1.35, end: 1.0).animate(
                              CurvedAnimation(
                                parent: anim,
                                curve: Curves.easeOut,
                              ),
                            ),
                            // A fade layer only while the number changes,
                            // so the settled HUD can be one still raster.
                            child: AnimatedBuilder(
                              animation: anim,
                              builder: (_, c) => anim.value >= 1
                                  ? c!
                                  : Opacity(opacity: anim.value, child: c),
                              child: child,
                            ),
                          ),
                          child: Text(
                            '${math.max(0, left)}',
                            key: ValueKey(left),
                            style: SigType.movesNumber.copyWith(
                              color: level == SigMovesLevel.normal
                                  ? p.text
                                  : colour,
                              fontSize: left >= 100 ? 28 : 36,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (charge > 0 && gained > 0)
                  Positioned(
                    right: -10,
                    top: -6 - 14 * charge,
                    child: Opacity(
                      opacity: charge,
                      child: Text(
                        '+$gained',
                        style: SigType.label.copyWith(
                          color: p.success,
                          fontSize: 18,
                          shadows: [Shadow(color: p.shadow, blurRadius: 6)],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SigArt(
                    size: 16,
                    look: (level, colour, p),
                    draw: (c) => switch (level) {
                      SigMovesLevel.zero => _cross(c, colour),
                      SigMovesLevel.low ||
                      SigMovesLevel.critical => _warn(c, p, colour),
                      SigMovesLevel.normal => c.drawPath(
                        SigIcons.bolt(0.95),
                        Paint()..color = colour,
                      ),
                    },
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      level.label.replaceAll(' ', '\n'),
                      softWrap: false,
                      style: SigType.label.copyWith(
                        color: level == SigMovesLevel.normal
                            ? p.textMuted
                            : colour,
                        fontSize: 11,
                        height: 1.1,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void _warn(Canvas c, SignaturePalette p, Color colour) {
    c
      ..drawPath(
        SigInk.poly([
          const Offset(0, -0.95),
          const Offset(1, 0.8),
          const Offset(-1, 0.8),
        ]),
        Paint()..color = colour,
      )
      ..drawLine(
        const Offset(0, -0.3),
        const Offset(0, 0.25),
        SigInk(c, p).line(p.onAccent, 0.2),
      )
      ..drawCircle(const Offset(0, 0.55), 0.11, Paint()..color = p.onAccent);
  }

  static void _cross(Canvas c, Color colour) {
    final paint = Paint()
      ..color = colour
      ..strokeWidth = 0.34
      ..strokeCap = StrokeCap.round;
    c
      ..drawLine(const Offset(-0.7, -0.7), const Offset(0.7, 0.7), paint)
      ..drawLine(const Offset(0.7, -0.7), const Offset(-0.7, 0.7), paint);
  }
}

class _ChargeRing extends CustomPainter {
  _ChargeRing(this.p, this.colour, this.fraction);

  final SignaturePalette p;
  final Color colour;
  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2 - 4;
    final c = size.center(Offset.zero);
    const segments = 12;
    // A recessed track under the segments.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..color = p.surfaceEdge.withValues(alpha: 0.55),
    );
    final lit = (fraction.clamp(0.0, 1.0) * segments).ceil();
    for (var i = 0; i < segments; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / segments;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        a + 0.06,
        2 * math.pi / segments - 0.12,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round
          ..color = i < lit ? colour : p.surfaceEdge,
      );
    }
  }

  @override
  bool shouldRepaint(_ChargeRing old) =>
      old.fraction != fraction || old.colour != colour;
}

/// A warning ring rolling out of the counter ([k] 0…1).
class _Countdown extends CustomPainter {
  _Countdown(this.colour, this.k);

  final Color colour;
  final double k;

  @override
  void paint(Canvas canvas, Size size) {
    final ease = Curves.easeOutCubic.transform(k);
    canvas.drawCircle(
      size.center(Offset.zero),
      size.shortestSide / 2 * (0.92 + 0.42 * ease),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * (1 - ease) + 1
        ..color = colour.withValues(alpha: 0.8 * (1 - k)),
    );
  }

  @override
  bool shouldRepaint(_Countdown old) => old.k != k || old.colour != colour;
}
