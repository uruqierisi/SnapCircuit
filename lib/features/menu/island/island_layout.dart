import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/game/progression/world_power.dart';

/// A building the Home island earns with real campaign progress
/// (Phase 18.2, D-074), on one of the island's four pads.
enum IslandProp {
  solar(25, IslandPad.frontLeft),
  turbine(100, IslandPad.backLeft),
  lab(250, IslandPad.backRight),
  dish(500, IslandPad.frontRight),
  fusion(1500, IslandPad.frontLeft),
  spire(3000, IslandPad.frontRight);

  const IslandProp(this.completed, this.pad);

  /// Completed levels that build it.
  final int completed;

  /// Where it stands. A later building on the same pad replaces the
  /// earlier one (the solar array grows into a fusion dome).
  final IslandPad pad;
}

/// The four building pads of the island artwork, as fractions of the
/// island image (measured on `assets/art/home/island.webp`).
enum IslandPad {
  backLeft(Offset(0.288, 0.262)),
  backRight(Offset(0.708, 0.262)),
  frontLeft(Offset(0.215, 0.445)),
  frontRight(Offset(0.782, 0.445));

  const IslandPad(this.centre);

  /// Pad centre, as a fraction of the island image.
  final Offset centre;
}

/// What the Home island shows of the player's real progress: the
/// buildings earned so far, how charged the reactor is in the current
/// world, and which world island floats in the distance.
final class IslandProgress {
  const IslandProgress({
    required this.completed,
    required this.world,
    required this.worldCharge,
    this.power = const WorldPower(0),
  });

  factory IslandProgress.of(ProgressView v) {
    final world = CampaignStructure.worldOf(v.current);
    final first = CampaignStructure.firstOfWorld(world);
    final last = math.min(
      first + CampaignStructure.levelsPerWorld - 1,
      v.levels,
    );
    final span = last - first + 1;
    return IslandProgress(
      completed: v.completedLevels,
      world: world,
      worldCharge: span <= 0 ? 0 : v.completedIn(first, last) / span,
      power: WorldPower(v.completedIn(first, last)),
    );
  }

  /// Levels completed in the whole campaign.
  final int completed;

  /// 0-based campaign world of the current level.
  final int world;

  /// Completed share of the current world, 0…1.
  final double worldCharge;

  /// The current world's powered objects (Phase 18F Living World).
  final WorldPower power;

  /// The buildings standing, one per pad, the latest earned on each pad.
  List<IslandProp> get built {
    final byPad = <IslandPad, IslandProp>{};
    for (final prop in IslandProp.values) {
      if (completed >= prop.completed) byPad[prop.pad] = prop;
    }
    return [for (final pad in IslandPad.values) ?byPad[pad]];
  }

  /// The next building and the completed levels it needs; null when all
  /// are built.
  IslandProp? get next {
    for (final prop in IslandProp.values) {
      if (completed < prop.completed) return prop;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is IslandProgress &&
      other.completed == completed &&
      other.world == world &&
      other.worldCharge == worldCharge &&
      other.power == power;

  @override
  int get hashCode => Object.hash(completed, world, worldCharge, power);
}

/// Fixed points of the island artwork, as fractions of the image.
abstract final class IslandSpots {
  /// Where the mascot stands (the bottom centre of its hover base).
  static const Offset mascotFeet = Offset(0.5, 0.585);

  /// Mascot height as a share of the island width.
  static const double mascotHeight = 0.30;

  /// Building width as a share of the island width.
  static const double propWidth = 0.25;

  /// The reactor coil (glow centre) and its half-size.
  static const Offset coil = Offset(0.5, 0.225);
  static const Size coilHalf = Size(0.055, 0.085);

  /// The beacon at the top of the reactor.
  static const Offset beacon = Offset(0.5, 0.03);

  /// The four plaza lamps.
  static const List<Offset> lamps = [
    Offset(0.330, 0.345),
    Offset(0.668, 0.345),
    Offset(0.327, 0.483),
    Offset(0.672, 0.483),
  ];

  /// The five cyan lights in the island rim, left to right.
  /// The two painted waterfalls under the rim (measured on the art).
  static const List<Rect> waterfalls = [
    Rect.fromLTRB(0.247, 0.672, 0.289, 0.864),
    Rect.fromLTRB(0.712, 0.671, 0.751, 0.847),
  ];

  static const List<Offset> rimLights = [
    Offset(0.078, 0.518),
    Offset(0.245, 0.625),
    Offset(0.5, 0.668),
    Offset(0.757, 0.625),
    Offset(0.921, 0.518),
  ];
}
