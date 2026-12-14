import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/events/sig_event_icons.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/economy/power_spin.dart';
import 'package:snap_circuit/shared/signature/sig_booster_art.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// The Power Spin wheel (Phase 17, D-072): an original generator rotor.
/// Eight armature segments carry the prizes, a ring of indicator lamps
/// chases while it turns, and a copper contact brush at the top is the
/// pointer. [angle] is the rotor angle in radians; [speed] (0…1) drives
/// the lamp chase and brush flex; [lit] the landing glow of [landed].
class SigSpinWheel extends StatelessWidget {
  const SigSpinWheel({
    required this.palette,
    required this.wheel,
    required this.angle,
    this.speed = 0,
    this.landed,
    this.time = 0,
    super.key,
  });

  final SignaturePalette palette;
  final PowerSpinConfig wheel;
  final double angle;
  final double speed;
  final int? landed;
  final double time;

  /// The rotor angle that puts the centre of [section] under the brush.
  static double restingAngle(int section, int sections) =>
      -(section + 0.5) * 2 * math.pi / sections;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1,
    child: CustomPaint(
      painter: _WheelPainter(palette, wheel, angle, speed, landed, time),
    ),
  );
}

class _WheelPainter extends CustomPainter {
  _WheelPainter(
    this.p,
    this.wheel,
    this.angle,
    this.speed,
    this.landed,
    this.time,
  );

  final SignaturePalette p;
  final PowerSpinConfig wheel;
  final double angle;
  final double speed;
  final int? landed;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(r);
    _housing(canvas);
    canvas
      ..save()
      ..rotate(angle);
    _segments(canvas);
    canvas.restore();
    _lamps(canvas);
    _hub(canvas);
    _brush(canvas);
    canvas.restore();
  }

  void _housing(Canvas c) {
    final ink = SigInk(c, p);
    ink.glow(Offset.zero, 1.0, p.energyOf(0), 0.25 + 0.35 * speed);
    ink.solid(SigInk.circle(0, 0, 0.98), SigInk.mix(p.tray, p.trayRim, 0.3));
    c.drawCircle(Offset.zero, 0.86, Paint()..color = p.groove);
  }

  void _segments(Canvas c) {
    final n = wheel.sections.length;
    final sweep = 2 * math.pi / n;
    for (var i = 0; i < n; i++) {
      final start = -math.pi / 2 + i * sweep;
      final path = Path()
        ..moveTo(0, 0)
        ..arcTo(
          Rect.fromCircle(center: Offset.zero, radius: 0.84),
          start,
          sweep,
          false,
        )
        ..close();
      final base = i.isEven ? p.surface : p.surfaceHigh;
      final win = landed == i;
      c
        ..drawPath(
          path,
          Paint()
            ..color = win
                ? SigInk.mix(
                    base,
                    p.energyOf(0),
                    0.35 + 0.15 * math.sin(time * 6),
                  )
                : base,
        )
        ..drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.025
            ..color = p.gold,
        );
      // The prize sits upright along the segment's centre line.
      final mid = start + sweep / 2;
      c
        ..save()
        ..translate(math.cos(mid) * 0.56, math.sin(mid) * 0.56)
        ..rotate(mid + math.pi / 2)
        ..scale(0.2);
      _prize(c, wheel.sections[i].prize);
      c.restore();
    }
  }

  void _prize(Canvas c, SpinPrize prize) {
    switch (prize) {
      case SpinGift(reward: DailyCoins()):
        SigIcons.coin(c, p);
      case SpinGift(reward: DailyBooster(:final booster)):
        SigBoosterArt.paint(c, p, booster);
      case SpinLives():
        SigIcons.heart(c, p);
      case SpinCrate(:final crate):
        SigEventIcons.crate(c, p, crate.tier);
    }
  }

  void _lamps(Canvas c) {
    const count = 24;
    final chase = (time * (2 + 10 * speed)).floor();
    for (var i = 0; i < count; i++) {
      final a = i * 2 * math.pi / count;
      final at = Offset(math.cos(a), math.sin(a)) * 0.92;
      final on = speed > 0.02
          ? (i + chase) % 3 == 0
          : (landed != null || i.isEven);
      final colour = on ? p.gold : SigInk.mix(p.tray, p.groove, 0.5);
      if (on) SigInk(c, p).glow(at, 0.07, p.gold, 0.8);
      c.drawCircle(at, 0.032, Paint()..color = colour);
    }
  }

  void _hub(Canvas c) {
    final ink = SigInk(c, p);
    ink.solid(SigInk.circle(0, 0, 0.2), p.gold);
    ink.solid(SigInk.circle(0, 0, 0.13), p.surfaceHigh);
    c.drawPath(SigIcons.bolt(0.16), Paint()..color = p.energyOf(0));
  }

  /// The contact brush at the top: it flexes as segments pass under it.
  void _brush(Canvas c) {
    final n = wheel.sections.length;
    final phase = ((angle / (2 * math.pi / n)) % 1 + 1) % 1;
    final flex = speed > 0.02 ? math.sin(phase * math.pi) * 0.12 * speed : 0;
    c
      ..save()
      ..translate(0, -0.95)
      ..rotate(flex.toDouble());
    final ink = SigInk(c, p);
    ink.solid(
      SigInk.poly(const [
        Offset(-0.11, -0.08),
        Offset(0.11, -0.08),
        Offset(0, 0.2),
      ]),
      SigInk.mix(p.gold, p.coinShade, 0.4),
    );
    c.restore();
  }

  @override
  bool shouldRepaint(_WheelPainter old) =>
      old.angle != angle ||
      old.speed != speed ||
      old.landed != landed ||
      old.time != time ||
      old.p != p;
}
