import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';
import 'package:snap_circuit/features/menu/island/island_layout.dart';
import 'package:snap_circuit/game/progression/world_power.dart';

/// Where each powerable object sits in the island artwork, as fractions of
/// the image (measured on `assets/art/home/island.webp`, Phase 18F).
abstract final class IslandPowerSpots {
  /// The plaza's gold circuit emblem: its ring and its vertical trace.
  static const Offset emblem = Offset(0.5, 0.505);
  static const double emblemRadius = 0.026;
  static const Offset traceTop = Offset(0.5, 0.445);
  static const Offset traceBottom = Offset(0.5, 0.585);

  /// The painted rim light bars (centres in [IslandSpots.rimLights]) as
  /// half-sizes: the side bars stand upright, the front ones lie flat.
  static const List<Size> rimHalf = [
    Size(0.014, 0.03),
    Size(0.034, 0.013),
    Size(0.038, 0.012),
    Size(0.034, 0.013),
    Size(0.014, 0.03),
  ];

  /// The lamp heads (centres in [IslandSpots.lamps]) and their radius.
  static const double lampRadius = 0.014;

  /// The small upright light at the reactor's base and its half-size.
  static const Offset reactorBase = Offset(0.5, 0.35);
  static const Size reactorBaseHalf = Size(0.009, 0.022);

  /// The beacon orb at the top of the reactor and its radius.
  static const double beaconRadius = 0.016;

  /// The pad borders, corners in drawing order: back left, back right,
  /// front left, front right.
  static const List<List<Offset>> pads = [
    [
      Offset(0.205, 0.272),
      Offset(0.296, 0.224),
      Offset(0.392, 0.266),
      Offset(0.3, 0.317),
    ],
    [
      Offset(0.612, 0.266),
      Offset(0.708, 0.224),
      Offset(0.8, 0.272),
      Offset(0.712, 0.317),
    ],
    [
      Offset(0.128, 0.432),
      Offset(0.243, 0.388),
      Offset(0.312, 0.465),
      Offset(0.192, 0.505),
    ],
    [
      Offset(0.688, 0.465),
      Offset(0.757, 0.388),
      Offset(0.872, 0.432),
      Offset(0.808, 0.505),
    ],
  ];
}

/// The Living World layer of the Home island (Phase 18F §12): objects of
/// the current world that have no power yet are dimmed, and the objects
/// that do (as [power] says, from real campaign progress) carry light and
/// energy. Drawn between the island art and its buildings.
class IslandPowerPainter extends CustomPainter {
  IslandPowerPainter({
    required this.time,
    required this.power,
    required this.night,
  }) : super(repaint: time);

  final ValueListenable<double> time;
  final WorldPower power;
  final bool night;

  /// Which rim bars each part powers.
  static bool rimLit(WorldPower power, int i) =>
      i < 2 ? power.powers(WorldPart.rimWest) : power.powers(WorldPart.rimAll);

  /// Which lamps each part powers (front pair first).
  static bool lampLit(WorldPower power, int i) => i >= 2
      ? power.powers(WorldPart.frontLamps)
      : power.powers(WorldPart.district);

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final w = size.width;
    final h = size.height;
    Offset at(Offset f) => Offset(f.dx * w, f.dy * h);
    final off = Paint()..color = ArtTones.unlit.withValues(alpha: 0.72);
    final pulse = 0.5 + 0.5 * math.sin(t * 2 * math.pi / 2.4);

    // Unpowered painted lights go dark.
    for (final (i, f) in IslandSpots.rimLights.indexed) {
      if (rimLit(power, i)) continue;
      final half = IslandPowerSpots.rimHalf[i];
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: at(f),
            width: half.width * 2 * w,
            height: half.height * 2 * h,
          ),
          Radius.circular(half.shortestSide * w),
        ),
        off,
      );
    }
    for (final (i, f) in IslandSpots.lamps.indexed) {
      if (lampLit(power, i)) continue;
      canvas.drawCircle(at(f), IslandPowerSpots.lampRadius * w, off);
    }
    if (!power.powers(WorldPart.coil)) {
      final c = at(IslandSpots.coil);
      canvas
        ..drawOval(
          Rect.fromCenter(
            center: c,
            width: IslandSpots.coilHalf.width * 2.1 * w,
            height: IslandSpots.coilHalf.height * 2.1 * h,
          ),
          Paint()..color = ArtTones.unlit.withValues(alpha: 0.62),
        )
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: at(IslandPowerSpots.reactorBase),
              width: IslandPowerSpots.reactorBaseHalf.width * 2 * w,
              height: IslandPowerSpots.reactorBaseHalf.height * 2 * h,
            ),
            Radius.circular(IslandPowerSpots.reactorBaseHalf.width * w),
          ),
          off,
        );
    }
    if (!power.powers(WorldPart.beacon)) {
      canvas.drawCircle(
        at(IslandSpots.beacon),
        IslandPowerSpots.beaconRadius * w,
        off,
      );
    }

    // Powered objects: energy along real paths.
    final energy = Paint()
      ..color = ArtTones.energy.withValues(alpha: 0.55 + 0.3 * pulse)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * 0.006
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.003);
    if (power.powers(WorldPart.emblem)) {
      canvas
        ..drawCircle(
          at(IslandPowerSpots.emblem),
          IslandPowerSpots.emblemRadius * w,
          energy,
        )
        ..drawLine(
          at(IslandPowerSpots.traceTop),
          at(IslandPowerSpots.traceBottom),
          energy,
        );
    }
    if (power.powers(WorldPart.district)) {
      // Traces run from the emblem to each lamp, a pulse travelling out.
      for (final f in IslandSpots.lamps) {
        final from = at(IslandPowerSpots.emblem);
        final to = at(f);
        canvas.drawLine(
          from,
          to,
          Paint()
            ..color = ArtTones.energy.withValues(alpha: 0.28)
            ..strokeWidth = w * 0.004
            ..strokeCap = StrokeCap.round,
        );
        final k = (t / 1.6) % 1.0;
        canvas.drawCircle(
          Offset.lerp(from, to, k) ?? from,
          w * 0.006,
          Paint()
            ..color = ArtTones.spark.withValues(alpha: 0.9 * (1 - k))
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.004),
        );
      }
    }
    for (final (i, part) in [
      WorldPart.backPads,
      WorldPart.backPads,
      WorldPart.frontPads,
      WorldPart.frontPads,
    ].indexed) {
      if (!power.powers(part)) continue;
      final pad = IslandPowerSpots.pads[i];
      canvas.drawPath(
        Path()..addPolygon([for (final c in pad) at(c)], true),
        energy,
      );
    }
    if (power.powers(WorldPart.waterfalls)) {
      for (final r in IslandSpots.waterfalls) {
        final rect = Rect.fromLTRB(
          r.left * w,
          r.top * h,
          r.right * w,
          r.bottom * h,
        );
        final y = rect.top + rect.height * ((t / 2.2) % 1.0);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(rect.center.dx, y),
            width: rect.width * 1.6,
            height: rect.width * 1.2,
          ),
          Paint()
            ..color = ArtTones.energy.withValues(alpha: night ? 0.5 : 0.35)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, rect.width * 0.5),
        );
      }
    }
  }

  @override
  bool shouldRepaint(IslandPowerPainter old) =>
      old.power != power || old.night != night || old.time != time;
}
