import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';
import 'package:snap_circuit/features/menu/island/island_layout.dart';
import 'package:snap_circuit/features/menu/island/island_power.dart';
import 'package:snap_circuit/game/progression/world_power.dart';

/// The static half of the Living World on the Home island (Phase 18F §12):
/// the painted lights of objects that have no power yet go dark. It only
/// changes with [power], so it repaints only then and stays cached under
/// the animated [IslandPowerPainter] (performance pass: the shading no
/// longer redraws every frame). Phase 18F.1 §18 moved the planned pad
/// outlines here from the animated painter: they never move either.
class IslandShadePainter extends CustomPainter {
  const IslandShadePainter({required this.power, this.occupied = const {}});

  final WorldPower power;

  /// Pads that already hold a building: no planned outline there.
  final Set<IslandPad> occupied;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Offset at(Offset f) => Offset(f.dx * w, f.dy * h);
    final off = Paint()..color = ArtTones.unlit.withValues(alpha: 0.72);

    // Unpowered painted lights go dark.
    for (final (i, f) in IslandSpots.rimLights.indexed) {
      if (IslandPowerPainter.rimLit(power, i)) continue;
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
      if (IslandPowerPainter.lampLit(power, i)) continue;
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
    for (final (i, part) in IslandPowerPainter.padParts.indexed) {
      if (power.powers(part) || occupied.contains(IslandPad.values[i])) {
        continue;
      }
      IslandPowerPainter.paintPlanned(canvas, [
        for (final c in IslandPowerSpots.pads[i]) at(c),
      ], w);
    }
    if (!power.powers(WorldPart.beacon)) {
      canvas.drawCircle(
        at(IslandSpots.beacon),
        IslandPowerSpots.beaconRadius * w,
        off,
      );
    }
  }

  @override
  bool shouldRepaint(IslandShadePainter old) =>
      old.power != power || !setEquals(old.occupied, occupied);
}
