import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/economy/power_spin.dart';

/// The Power Spin machine (Phase 18B): an original energy generator built
/// from layered art. A pedestal carries the rotor; each of its eight
/// armature faces holds its prize's real artwork; the reactor core at the
/// hub charges, the clamp pointer at the top kicks as each spoke passes,
/// and an energy arc runs round the rim while it turns.
///
/// Pure presentation: [angle] is the rotor angle in radians, [speed]
/// 0…1 the visible velocity, [charge] 0…1 the reactor's charge, [kick]
/// 0…1 the pointer's last spoke impact, [landed] the lit section.
class SigSpinMachine extends StatelessWidget {
  const SigSpinMachine({
    required this.palette,
    required this.wheel,
    required this.angle,
    this.speed = 0,
    this.charge = 0,
    this.kick = 0,
    this.landed,
    this.time = 0,
    this.pedestal = true,
    this.lit = 1,
    super.key,
  });

  /// Stands on its own pedestal; false when mounted in the generator
  /// chamber's ring (Phase 18C), where the machine is the rotor only.
  final bool pedestal;

  /// Strength of the winning face's light, 0…1 (it switches on after
  /// the settle in the generator).
  final double lit;

  final SignaturePalette palette;
  final PowerSpinConfig wheel;
  final double angle;
  final double speed;
  final double charge;
  final double kick;
  final int? landed;
  final double time;

  /// The rotor angle that puts the centre of [section] under the pointer.
  static double restingAngle(int section, int sections) =>
      -(section + 0.5) * 2 * math.pi / sections;

  /// Height of the machine for a rotor [width]: the pedestal below.
  static double heightFor(double width) => width * 1.16;

  /// Decoded widths: sharp at the sheet's 280 dp on a 3× screen.
  static const int rotorDecode = 840;
  static const int partDecode = 384;

  /// Art for a prize on the rotor.
  static String prizeArt(SpinPrize prize) => switch (prize) {
    SpinGift(reward: DailyCoins(:final amount)) => ArtAssets.reward(
      amount <= 60 ? 'coin_pile' : 'coin_pouch',
    ),
    SpinGift(reward: DailyBooster(:final booster)) => ArtAssets.reward(
      'booster_${booster.code}',
    ),
    SpinLives() => ArtAssets.reward('lives_refill'),
    SpinCrate(:final crate) => ArtAssets.reward('crate_${crate.tier.name}'),
  };

  /// Every image the machine draws, to decode before it appears.
  static Iterable<ImageProvider> images(PowerSpinConfig wheel) => [
    _img(ArtAssets.spinRotor, rotorDecode),
    _img(ArtAssets.spinReactor, partDecode),
    _img(ArtAssets.spinPointer, partDecode),
    _img(ArtAssets.spinPedestal, partDecode),
    for (final s in wheel.sections) _img(prizeArt(s.prize), 160),
  ];

  static ImageProvider _img(String asset, int width) =>
      ResizeImage(AssetImage(asset), width: width);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final w = box.maxWidth;
      final r = w / 2;
      final n = wheel.sections.length;
      final sweep = 2 * math.pi / n;
      final energy = palette.energyOf(0);
      return SizedBox(
        width: w,
        height: pedestal ? heightFor(w) : w,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Pedestal: the rotor's base, set under its lower rim.
            if (pedestal)
              Positioned(
                left: w * 0.1,
                right: w * 0.1,
                top: w * 0.72,
                child: _art(ArtAssets.spinPedestal, partDecode),
              ),
            // Charge glow behind the rotor.
            Positioned(
              left: -w * 0.08,
              top: -w * 0.08,
              width: w * 1.16,
              height: w * 1.16,
              child: CustomPaint(
                painter: _Halo(energy, 0.18 + 0.35 * charge + 0.3 * speed),
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              width: w,
              height: w,
              child: Transform.rotate(
                angle: angle,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: _art(ArtAssets.spinRotor, rotorDecode),
                    ),
                    if (landed case final win? when lit > 0)
                      Positioned.fill(
                        child: Opacity(
                          opacity: lit.clamp(0.0, 1.0),
                          child: CustomPaint(
                            painter: _Lit(win, n, energy, time),
                          ),
                        ),
                      ),
                    for (var i = 0; i < n; i++)
                      _prize(i, r, sweep, wheel.sections[i].prize),
                  ],
                ),
              ),
            ),
            // Energy arc running round the rim while it turns.
            Positioned(
              left: 0,
              top: 0,
              width: w,
              height: w,
              child: CustomPaint(painter: _RimArc(energy, speed, charge, time)),
            ),
            // Reactor core over the hub.
            Positioned(
              left: r - w * 0.15,
              top: r - w * 0.15,
              width: w * 0.3,
              height: w * 0.3,
              child: Transform.scale(
                scale: 1 + 0.06 * charge + 0.02 * math.sin(time * 3),
                child: _art(ArtAssets.spinReactor, partDecode),
              ),
            ),
            // Clamp pointer: pivots at its cap and kicks on each spoke.
            Positioned(
              left: r - w * 0.1,
              top: -w * 0.1,
              width: w * 0.2,
              height: w * 0.2,
              child: Transform.rotate(
                alignment: Alignment.topCenter,
                angle: -0.32 * kick,
                child: _art(ArtAssets.spinPointer, partDecode),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _prize(int i, double r, double sweep, SpinPrize prize) {
    final mid = -math.pi / 2 + (i + 0.5) * sweep;
    final at = r * 0.6;
    final side = r * 0.38;
    return Positioned(
      left: r + math.cos(mid) * at - side / 2,
      top: r + math.sin(mid) * at - side / 2,
      width: side,
      height: side,
      child: Transform.rotate(
        angle: mid + math.pi / 2,
        child: _art(prizeArt(prize), 160),
      ),
    );
  }

  static Widget _art(String asset, int decode) => Image(
    image: _img(asset, decode),
    fit: BoxFit.contain,
    filterQuality: FilterQuality.medium,
    gaplessPlayback: true,
  );
}

class _Halo extends CustomPainter {
  _Halo(this.colour, this.k);

  final Color colour;
  final double k;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            colour.withValues(alpha: k.clamp(0, 1)),
            colour.withValues(alpha: 0),
          ],
          stops: const [0.62, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  @override
  bool shouldRepaint(_Halo old) => old.k != k || old.colour != colour;
}

/// The winning face glows (drawn in rotor space).
class _Lit extends CustomPainter {
  _Lit(this.section, this.sections, this.colour, this.time);

  final int section;
  final int sections;
  final Color colour;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * 0.84;
    final sweep = 2 * math.pi / sections;
    final start = -math.pi / 2 + section * sweep;
    final pulse = 0.42 + 0.16 * math.sin(time * 5);
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy)
        ..arcTo(Rect.fromCircle(center: c, radius: r), start, sweep, false)
        ..close(),
      Paint()
        ..shader = RadialGradient(
          colors: [
            colour.withValues(alpha: 0),
            colour.withValues(alpha: pulse),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  @override
  bool shouldRepaint(_Lit old) => old.time != time || old.section != section;
}

/// Two bright arcs chasing round the rim's cyan channel.
class _RimArc extends CustomPainter {
  _RimArc(this.colour, this.speed, this.charge, this.time);

  final Color colour;
  final double speed;
  final double charge;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final k = math.max(speed, charge * 0.6);
    if (k < 0.02) return;
    final c = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: c, radius: size.shortestSide * 0.44);
    final head = time * (3 + 9 * speed);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = size.shortestSide * 0.018
      ..color = colour.withValues(alpha: 0.85 * k);
    for (final offset in const [0.0, math.pi]) {
      canvas.drawArc(rect, head + offset, 0.5 + 0.9 * speed, false, paint);
    }
  }

  @override
  bool shouldRepaint(_RimArc old) =>
      old.time != time || old.speed != speed || old.charge != charge;
}
