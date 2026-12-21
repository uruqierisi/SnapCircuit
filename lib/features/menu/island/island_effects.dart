import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';
import 'package:snap_circuit/features/menu/island/island_layout.dart';
import 'package:snap_circuit/features/menu/island/island_power.dart';
import 'package:snap_circuit/game/progression/world_power.dart';

/// The live light over the island artwork (Phase 18.2): the reactor coil
/// breathes with the current world's charge, sparks rise from it, the
/// rim lights pulse in turn and, at night, the lamps glow. [time] is in
/// seconds; with a fixed time the painter draws a still frame. Only the
/// objects [power] has switched on animate (Phase 18F Living World).
class IslandEffectsPainter extends CustomPainter {
  IslandEffectsPainter({
    required this.time,
    required this.charge,
    required this.night,
    this.power = const WorldPower(500),
  }) : super(repaint: time);

  final ValueListenable<double> time;

  /// The current world's completion, 0…1: a fuller world, a brighter core.
  final double charge;
  final bool night;
  final WorldPower power;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final w = size.width;
    Offset at(Offset f) => Offset(f.dx * w, f.dy * size.height);

    _reactor(canvas, size, t);
    _rim(canvas, w, t, at);
    if (!night) return;
    // Lamps at night: warm pools of light.
    for (final (i, f) in IslandSpots.lamps.indexed) {
      if (!IslandPowerPainter.lampLit(power, i)) continue;
      final flicker = 0.9 + 0.1 * math.sin(t * 7 + i * 2);
      canvas.drawCircle(
        at(f),
        w * 0.045,
        Paint()
          ..color = ArtTones.lamp.withValues(alpha: 0.42 * flicker)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.03),
      );
    }
  }

  void _reactor(Canvas canvas, Size size, double t) {
    final w = size.width;
    Offset at(Offset f) => Offset(f.dx * w, f.dy * size.height);
    // Beacon on top of the reactor: a slow blink.
    if (power.powers(WorldPart.beacon)) {
      final beacon = (math.sin(t * 2 * math.pi / 1.8) + 1) / 2;
      canvas.drawCircle(
        at(IslandSpots.beacon),
        w * (0.018 + 0.01 * beacon),
        Paint()
          ..color = ArtTones.energy.withValues(alpha: 0.25 + 0.35 * beacon)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.014),
      );
    }
    if (!power.powers(WorldPart.coil)) return;
    // Reactor coil: a breathing glow, brighter as the world fills.
    final breath = 0.5 + 0.5 * math.sin(t * 2 * math.pi / 2.6);
    final strength = 0.35 + 0.45 * charge + 0.2 * breath;
    final coil = at(IslandSpots.coil);
    final half = Size(
      IslandSpots.coilHalf.width * w,
      IslandSpots.coilHalf.height * size.height,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: coil,
        width: half.width * 3.2,
        height: half.height * 2.6,
      ),
      Paint()
        ..color = ArtTones.energy.withValues(alpha: 0.32 * strength)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, half.width * 0.9),
    );

    // A spark climbs the coil every 0.7 s.
    for (var i = 0; i < 3; i++) {
      final k = ((t / 2.1) + i / 3) % 1.0;
      final y = coil.dy + half.height * (0.9 - 1.8 * k);
      final x = coil.dx + math.sin((k + i) * 9) * half.width * 0.5;
      canvas.drawCircle(
        Offset(x, y),
        w * 0.006 * (1 - k * 0.5),
        Paint()
          ..color = ArtTones.spark.withValues(alpha: 0.9 * (1 - k))
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.004),
      );
    }
  }

  void _rim(Canvas canvas, double w, double t, Offset Function(Offset) at) {
    // Rim lights: a wave travels left to right over the powered bars.
    for (final (i, f) in IslandSpots.rimLights.indexed) {
      if (!IslandPowerPainter.rimLit(power, i)) continue;
      final wave = math.max(0, math.sin(t * 2.2 - i * 0.9));
      canvas.drawOval(
        Rect.fromCenter(center: at(f), width: w * 0.08, height: w * 0.035),
        Paint()
          ..color = ArtTones.energy.withValues(
            alpha: (night ? 0.35 : 0.12) + 0.4 * wave,
          )
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.02),
      );
    }
  }

  @override
  bool shouldRepaint(IslandEffectsPainter old) =>
      old.charge != charge ||
      old.night != night ||
      old.power != power ||
      old.time != time;
}
