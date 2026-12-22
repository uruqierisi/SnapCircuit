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

  /// The plaza disc's rim (Phase 18F.1 §14): Ohmi stands on the emblem,
  /// so the first milestone also lights the rim around him.
  static const Rect plazaRim = Rect.fromLTRB(0.331, 0.444, 0.681, 0.587);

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

/// The animated Living World layer of the Home island (Phase 18F §12):
/// the objects [power] switched on (from real campaign progress) carry
/// light and energy. The unpowered ones are dimmed by the static
/// [IslandShadePainter] below it. With nothing powered yet nothing
/// animates, so it does not repaint on every tick.
class IslandPowerPainter extends CustomPainter {
  IslandPowerPainter({
    required this.time,
    required this.power,
    required this.night,
    this.occupied = const {},
  }) : super(repaint: power.cleared > 0 ? time : null);

  final ValueListenable<double> time;
  final WorldPower power;
  final bool night;

  /// Pads that already hold a building: no planned outline there.
  final Set<IslandPad> occupied;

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
    final pulse = 0.5 + 0.5 * math.sin(t * 2 * math.pi / 2.4);

    // Powered objects: energy along real paths.
    // A soft halo stroke under a bright core stroke: the glow without a
    // per-frame blur (Phase 18F performance pass).
    final halo = Paint()
      ..color = ArtTones.energy.withValues(alpha: 0.18 + 0.12 * pulse)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = w * 0.014;
    final core = Paint()
      ..color = ArtTones.energy.withValues(alpha: 0.55 + 0.3 * pulse)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = w * 0.005;
    void glowCircle(Offset c, double r) => canvas
      ..drawCircle(c, r, halo)
      ..drawCircle(c, r, core);
    void glowLine(Offset a, Offset b) => canvas
      ..drawLine(a, b, halo)
      ..drawLine(a, b, core);
    if (power.powers(WorldPart.emblem)) {
      glowCircle(
        at(IslandPowerSpots.emblem),
        IslandPowerSpots.emblemRadius * w,
      );
      glowLine(at(IslandPowerSpots.traceTop), at(IslandPowerSpots.traceBottom));
      const rim = IslandPowerSpots.plazaRim;
      final oval = Rect.fromLTRB(
        rim.left * w,
        rim.top * h,
        rim.right * w,
        rim.bottom * h,
      );
      canvas
        ..drawOval(oval, halo)
        ..drawOval(oval, core);
      // A spark circling the rim: the plaza is live.
      final a = t / 3.2 * 2 * math.pi;
      _soft(
        canvas,
        oval.center +
            Offset(math.cos(a) * oval.width / 2, math.sin(a) * oval.height / 2),
        w * 0.014,
        ArtTones.spark.withValues(alpha: 0.85),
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
        _soft(
          canvas,
          Offset.lerp(from, to, k) ?? from,
          w * 0.012,
          ArtTones.spark.withValues(alpha: 0.9 * (1 - k)),
        );
      }
    }
    for (final (i, part) in [
      WorldPart.backPads,
      WorldPart.backPads,
      WorldPart.frontPads,
      WorldPart.frontPads,
    ].indexed) {
      final pad = IslandPowerSpots.pads[i];
      if (!power.powers(part)) {
        if (occupied.contains(IslandPad.values[i])) continue;
        _planned(canvas, [for (final c in pad) at(c)], w);
        continue;
      }
      final border = Path()..addPolygon([for (final c in pad) at(c)], true);
      canvas
        ..drawPath(border, halo)
        ..drawPath(border, core);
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
        _soft(
          canvas,
          Offset(rect.center.dx, y),
          rect.width * 1.1,
          ArtTones.energy.withValues(alpha: night ? 0.5 : 0.35),
        );
      }
    }
  }

  /// A pad still waiting for its milestone (Phase 18F.1 §14.2): a faint
  /// dashed construction outline, the shape its powered border will take.
  static void _planned(Canvas canvas, List<Offset> border, double w) {
    // Inset onto the grass: on the pad's white stone rim it would vanish.
    final centre = border.reduce((a, b) => a + b) / border.length.toDouble();
    final corners = [
      for (final c in border) Offset.lerp(c, centre, plannedInset) ?? c,
    ];
    final paint = Paint()
      ..color = ArtTones.energy.withValues(alpha: plannedAlpha)
      ..strokeWidth = w * 0.0045
      ..strokeCap = StrokeCap.round;
    final dash = w * 0.012;
    for (var i = 0; i < corners.length; i++) {
      final a = corners[i];
      final b = corners[(i + 1) % corners.length];
      final length = (b - a).distance;
      final n = (length / (dash * 2)).floor();
      for (var k = 0; k < n; k++) {
        final from = Offset.lerp(a, b, k * 2 * dash / length) ?? a;
        final to = Offset.lerp(a, b, (k * 2 + 1) * dash / length) ?? b;
        canvas.drawLine(from, to, paint);
      }
    }
  }

  /// Opacity of a planned pad's outline: a hint, not a lit object.
  static const double plannedAlpha = 0.5;

  /// How far the planned outline sits inside the pad border, toward its
  /// centre.
  static const double plannedInset = 0.18;

  /// A soft round glow: a radial gradient, far cheaper than a blur.
  static void _soft(Canvas canvas, Offset c, double r, Color colour) {
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(colors: [colour, colour.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  @override
  bool shouldRepaint(IslandPowerPainter old) =>
      old.power != power ||
      old.night != night ||
      old.time != time ||
      !setEquals(old.occupied, occupied);
}
