import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';

/// What the laboratory shows of the player's real progress. The lab
/// grows with the campaign: the reactor charges and gains rings, the city
/// behind the window lights up, and every collected device takes its
/// place, lit, in the display cabinets.
final class LabProgress {
  const LabProgress({
    required this.charge,
    required this.sectorsDone,
    required this.sectors,
    required this.collected,
    required this.complete,
  });

  /// The lab powers the current world (Phase 16, D-070): a campaign
  /// shorter than a world (the original 100 levels) is measured whole, as
  /// before; in the 10,000-level campaign each world is a lab to charge,
  /// with the device cabinets kept lit.
  factory LabProgress.of(ProgressView v) {
    final first = CampaignStructure.firstOfWorld(
      CampaignStructure.worldOf(v.current),
    );
    final last = math.min(
      first + CampaignStructure.levelsPerWorld - 1,
      v.levels,
    );
    final from = CampaignSectors.sectorOf(first);
    final to = CampaignSectors.sectorOf(last);
    var done = 0;
    for (var s = from; s <= to; s++) {
      if (v.sectorCompleted(s) >= CampaignSectors.size) done++;
    }
    final completed = v.completedIn(first, last);
    final span = last - first + 1;
    return LabProgress(
      charge: span <= 0 ? 0 : completed / span,
      sectorsDone: done,
      sectors: to - from + 1,
      collected: [for (final d in DeviceModel.collectable) v.isRevealed(d)],
      complete: completed >= span,
    );
  }

  /// A new player's lab.
  static final LabProgress empty = LabProgress(
    charge: 0,
    sectorsDone: 0,
    sectors: 10,
    collected: List.filled(DeviceModel.collectable.length, false),
    complete: false,
  );

  /// Completed levels over all levels, 0…1.
  final double charge;
  final int sectorsDone;
  final int sectors;

  /// One flag per [DeviceModel.collectable], in order.
  final List<bool> collected;
  final bool complete;

  /// Rings around the reactor core: one, plus one per third of the
  /// campaign, so the core visibly grows.
  int get rings => 1 + (charge * 3).floor().clamp(0, 3);

  /// Share of the city's windows that are lit (a little even at the start).
  double get cityLight => 0.12 + 0.88 * (sectorsDone / math.max(1, sectors));

  @override
  bool operator ==(Object other) =>
      other is LabProgress &&
      other.charge == charge &&
      other.sectorsDone == sectorsDone &&
      other.sectors == sectors &&
      other.complete == complete &&
      _sameFlags(other.collected, collected);

  static bool _sameFlags(List<bool> a, List<bool> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode =>
      Object.hash(charge, sectorsDone, sectors, complete, collected.length);
}

/// Where everything in the lab sits for a canvas [size]. Pure geometry,
/// shared by the still backdrop and the animated layer.
final class LabLayout {
  LabLayout(this.size)
    : w = size.width,
      h = size.height,
      u = math.min(size.width, size.height * 0.56) / 10;

  final Size size;
  final double w;
  final double h;

  /// One scene unit: a tenth of the usable width.
  final double u;

  double get horizon => h * 0.58;

  /// The big arched window onto the city.
  Rect get window => Rect.fromLTRB(w * 0.2, h * 0.07, w * 0.8, h * 0.52);

  Offset get reactorBase => Offset(w / 2, h * 0.71);
  double get reactorHeight => math.min(h * 0.42, u * 8.2);
  double get reactorRadius => math.min(w * 0.11, u * 1.15);

  /// Display cabinets on the side walls: five slots each.
  Rect get leftCabinet =>
      Rect.fromLTRB(w * 0.025, h * 0.17, w * 0.17, h * 0.55);
  Rect get rightCabinet =>
      Rect.fromLTRB(w * 0.83, h * 0.17, w * 0.975, h * 0.55);

  /// Centre of cabinet slot [i] (0…9: left top-down, then right).
  Offset slot(int i) {
    final cab = i < 5 ? leftCabinet : rightCabinet;
    final row = i % 5;
    final step = cab.height / 5;
    return Offset(cab.center.dx, cab.top + step * (row + 0.55));
  }

  double get slotExtent => math.min(leftCabinet.width * 0.32, h * 0.03);

  Offset get generator => Offset(w * 0.14, h * 0.71);
  Offset get batteries => Offset(w * 0.87, h * 0.69);

  /// The hover robot's resting point (high on the left, clear of the
  /// reactor) and the rover's floor line (in front of the batteries,
  /// above the hub's bottom cards).
  Offset get drone => Offset(w * 0.7, h * 0.32);
  double get roverFloor => h * 0.805;
  double get roverLeft => w * 0.6;
  double get roverRight => w * 0.84;

  /// Conduits carrying current along the floor, from the generator into
  /// the reactor, and from the reactor out to the batteries.
  List<Path> get conduits {
    final base = reactorBase;
    final r = reactorRadius;
    final g = generator;
    final b = batteries;
    final y1 = base.dy + u * 0.35;
    return [
      Path()
        ..moveTo(g.dx + u * 0.9, g.dy + u * 0.2)
        ..lineTo(g.dx + u * 1.6, g.dy + u * 0.2)
        ..lineTo(g.dx + u * 1.6, y1)
        ..lineTo(base.dx - r * 1.35, y1),
      Path()
        ..moveTo(base.dx + r * 1.35, y1)
        ..lineTo(b.dx - u * 1.5, y1)
        ..lineTo(b.dx - u * 1.5, b.dy + u * 0.4)
        ..lineTo(b.dx - u * 0.7, b.dy + u * 0.4),
    ];
  }
}

/// A repeatable pseudo-random value in 0…1 for index [i]: decorations
/// sit in the same place on every frame and every launch.
double labNoise(int i) {
  final x = math.sin(i * 12.9898 + 78.233) * 43758.5453;
  return x - x.floorToDouble();
}
