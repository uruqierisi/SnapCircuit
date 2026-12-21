import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/world_power.dart';

/// Five landmarks of each world island's artwork (Phase 18F §12.5), as
/// fractions of `assets/art/worlds/world_NN.webp`, measured per image:
/// the place each restored sector of that world lights up, in order
/// (sector 1 first). Every world has its own coordinates.
abstract final class WorldSpots {
  static const List<List<Offset>> byWorld = [
    // 1 Cottage: transformer box, window, two poles, chimney.
    [
      Offset(0.75, 0.50),
      Offset(0.41, 0.31),
      Offset(0.66, 0.17),
      Offset(0.85, 0.26),
      Offset(0.43, 0.14),
    ],
    // 2 Town: fountain, shop window, three pylons.
    [
      Offset(0.44, 0.55),
      Offset(0.33, 0.42),
      Offset(0.19, 0.17),
      Offset(0.77, 0.17),
      Offset(0.48, 0.04),
    ],
    // 3 Lab: conveyor, windows, tank, dish, dome.
    [
      Offset(0.55, 0.53),
      Offset(0.28, 0.32),
      Offset(0.82, 0.37),
      Offset(0.60, 0.11),
      Offset(0.38, 0.10),
    ],
    // 4 Battery plant: garage, three cells, chimney.
    [
      Offset(0.58, 0.55),
      Offset(0.36, 0.30),
      Offset(0.50, 0.25),
      Offset(0.64, 0.29),
      Offset(0.78, 0.16),
    ],
    // 5 Neon city: storefront, gamepad sign, towers, bolt sign.
    [
      Offset(0.48, 0.48),
      Offset(0.47, 0.36),
      Offset(0.32, 0.19),
      Offset(0.82, 0.43),
      Offset(0.74, 0.18),
    ],
    // 6 Substation: hut, transformers, two pylons, the arc.
    [
      Offset(0.73, 0.51),
      Offset(0.44, 0.42),
      Offset(0.20, 0.31),
      Offset(0.78, 0.25),
      Offset(0.50, 0.12),
    ],
    // 7 Factory: conveyor, gears, windows, tanks, chimney.
    [
      Offset(0.55, 0.60),
      Offset(0.26, 0.44),
      Offset(0.69, 0.33),
      Offset(0.31, 0.23),
      Offset(0.51, 0.20),
    ],
    // 8 Solar field: tower base, three panel rings, tower top.
    [
      Offset(0.49, 0.44),
      Offset(0.22, 0.38),
      Offset(0.78, 0.38),
      Offset(0.50, 0.62),
      Offset(0.49, 0.09),
    ],
    // 9 Dome: entrance pod, blocks, tank, tower, dome core.
    [
      Offset(0.48, 0.60),
      Offset(0.18, 0.42),
      Offset(0.84, 0.48),
      Offset(0.78, 0.17),
      Offset(0.48, 0.36),
    ],
    // 10 Crystal vault: the vault, four crystal clusters.
    [
      Offset(0.52, 0.48),
      Offset(0.29, 0.62),
      Offset(0.19, 0.52),
      Offset(0.83, 0.42),
      Offset(0.71, 0.19),
    ],
    // 11 Spire: three pods, the ring, the tip.
    [
      Offset(0.48, 0.72),
      Offset(0.18, 0.52),
      Offset(0.79, 0.52),
      Offset(0.50, 0.56),
      Offset(0.50, 0.06),
    ],
    // 12 Rail city: fountain, train, two towers, the needle.
    [
      Offset(0.54, 0.69),
      Offset(0.25, 0.58),
      Offset(0.33, 0.33),
      Offset(0.66, 0.29),
      Offset(0.51, 0.15),
    ],
    // 13 Magnet: the core, two arcs, the floating rock, the pole.
    [
      Offset(0.50, 0.48),
      Offset(0.20, 0.33),
      Offset(0.83, 0.29),
      Offset(0.50, 0.27),
      Offset(0.52, 0.07),
    ],
    // 14 Station: hub, pod, two panels, the dish.
    [
      Offset(0.48, 0.42),
      Offset(0.23, 0.55),
      Offset(0.27, 0.31),
      Offset(0.73, 0.50),
      Offset(0.56, 0.17),
    ],
    // 15 Volcano: the core, three lava streams, the crater.
    [
      Offset(0.50, 0.38),
      Offset(0.20, 0.62),
      Offset(0.82, 0.55),
      Offset(0.47, 0.80),
      Offset(0.50, 0.22),
    ],
    // 16 Ice works: door, tank, dome, big tank, its cap.
    [
      Offset(0.69, 0.56),
      Offset(0.18, 0.42),
      Offset(0.57, 0.46),
      Offset(0.41, 0.32),
      Offset(0.41, 0.05),
    ],
    // 17 Metropolis: bridge, two towers, the spine, the tip.
    [
      Offset(0.55, 0.66),
      Offset(0.20, 0.33),
      Offset(0.79, 0.35),
      Offset(0.50, 0.31),
      Offset(0.51, 0.07),
    ],
    // 18 Plasma: front core, two orbs, the junction, the top orb.
    [
      Offset(0.50, 0.51),
      Offset(0.24, 0.36),
      Offset(0.75, 0.36),
      Offset(0.50, 0.42),
      Offset(0.50, 0.15),
    ],
    // 19 Crystal grid: front, left and right crystals, centre, top.
    [
      Offset(0.42, 0.60),
      Offset(0.17, 0.42),
      Offset(0.75, 0.52),
      Offset(0.51, 0.33),
      Offset(0.56, 0.06),
    ],
    // 20 Citadel: the gate, two falls, the heart, the spire.
    [
      Offset(0.50, 0.50),
      Offset(0.25, 0.71),
      Offset(0.73, 0.71),
      Offset(0.50, 0.27),
      Offset(0.50, 0.06),
    ],
  ];

  /// How many of [world]'s landmarks are lit: one per restored sector.
  static int litCount(WorldPower power) =>
      (power.cleared ~/ CampaignStructure.levelsPerSector).clamp(
        0,
        CampaignStructure.sectorsPerWorld,
      );
}

/// The restored sectors of the current world, as warm light on its own
/// landmarks over the distant world island.
class WorldSpotsPainter extends CustomPainter {
  WorldSpotsPainter({
    required this.world,
    required this.power,
    required this.time,
  }) : super(repaint: WorldSpots.litCount(power) > 0 ? time : null);

  final int world;
  final WorldPower power;
  final ValueListenable<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    final spots = WorldSpots.byWorld[world % WorldSpots.byWorld.length];
    final lit = WorldSpots.litCount(power);
    final w = size.width;
    for (var i = 0; i < lit; i++) {
      final f = spots[i];
      final beat = 0.5 + 0.5 * math.sin(time.value * 2.4 + i * 1.3);
      final c = Offset(f.dx * w, f.dy * size.height);
      canvas
        // A radial gradient instead of a blur: same soft halo, a fraction
        // of the cost on every frame (Phase 18F performance pass).
        ..drawCircle(
          c,
          w * 0.11,
          Paint()
            ..shader = RadialGradient(
              colors: [
                ArtTones.energy.withValues(alpha: 0.28 + 0.22 * beat),
                ArtTones.energy.withValues(alpha: 0),
              ],
            ).createShader(Rect.fromCircle(center: c, radius: w * 0.11)),
        )
        ..drawCircle(
          c,
          w * 0.018,
          Paint()..color = ArtTones.spark.withValues(alpha: 0.7 + 0.3 * beat),
        );
    }
  }

  @override
  bool shouldRepaint(WorldSpotsPainter old) =>
      old.world != world || old.power != power || old.time != time;
}
