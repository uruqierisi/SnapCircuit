import 'package:snap_circuit/game/levels/campaign_structure.dart';

/// A visible object of the Home island that the player powers by clearing
/// levels in the current world (Phase 18F §12). Each one is a real place
/// in the island artwork; the renderer lights exactly these, in order.
enum WorldPart {
  /// The gold circuit emblem in the plaza: the first component to work.
  emblem,

  /// The two front plaza lamps.
  frontLamps,

  /// The reactor coil, the island's power station.
  coil,

  /// The back lamps and the gold traces across the plaza.
  district,

  /// The two western rim light bars (the island's machinery).
  rimWest,

  /// The remaining rim light bars: the whole rim runs.
  rimAll,

  /// The beacon on top of the reactor tower.
  beacon,

  /// The two back building pads' borders.
  backPads,

  /// The two front building pads' borders.
  frontPads,

  /// The waterfalls glow: the first sector is fully restored.
  waterfalls,

  /// Sectors 2–5 of the world, each a light on the distant world island.
  sector2,
  sector3,
  sector4,
  sector5,
}

/// One step of a world's restoration: clearing [levels] levels of the
/// current world powers [part]. [title] is the copy shown when it happens.
final class WorldMilestone {
  const WorldMilestone(this.levels, this.part, this.title);

  final int levels;
  final WorldPart part;
  final String title;
}

/// What the current world shows of the player's real progress, derived
/// from the campaign (the levels cleared in the current world), so it
/// needs no saved state and is the same after reopening the game.
final class WorldPower {
  const WorldPower(this.cleared);

  /// The cleared levels of the current world in [first]…[last].
  factory WorldPower.of(int Function(int first, int last) completedIn, int at) {
    final world = CampaignStructure.worldOf(at);
    final first = CampaignStructure.firstOfWorld(world);
    return WorldPower(
      completedIn(first, first + CampaignStructure.levelsPerWorld - 1),
    );
  }

  /// Early milestones come quickly (brief §12.2: levels 1, 3, 5 …), then
  /// each later sector of the world adds one more.
  static const List<WorldMilestone> milestones = [
    WorldMilestone(1, WorldPart.emblem, 'FIRST CIRCUIT LIVE!'),
    WorldMilestone(3, WorldPart.frontLamps, 'PLAZA LIGHTS ON!'),
    WorldMilestone(5, WorldPart.coil, 'REACTOR ONLINE!'),
    WorldMilestone(10, WorldPart.district, 'DISTRICT ONLINE!'),
    WorldMilestone(15, WorldPart.rimWest, 'MACHINERY ONLINE!'),
    WorldMilestone(20, WorldPart.rimAll, 'POWER RESTORED!'),
    WorldMilestone(30, WorldPart.beacon, 'BEACON ONLINE!'),
    WorldMilestone(50, WorldPart.backPads, 'HALF THE SECTOR POWERED!'),
    WorldMilestone(75, WorldPart.frontPads, 'SECTOR ALMOST FULL!'),
    WorldMilestone(100, WorldPart.waterfalls, 'SECTOR RESTORED!'),
    WorldMilestone(200, WorldPart.sector2, 'SECTOR 2 RESTORED!'),
    WorldMilestone(300, WorldPart.sector3, 'SECTOR 3 RESTORED!'),
    WorldMilestone(400, WorldPart.sector4, 'SECTOR 4 RESTORED!'),
    WorldMilestone(500, WorldPart.sector5, 'WORLD RESTORED!'),
  ];

  /// Levels cleared in the current world.
  final int cleared;

  /// Whether [part] has power.
  bool powers(WorldPart part) =>
      cleared >= milestones.firstWhere((m) => m.part == part).levels;

  /// The objects with power, in the order they came on.
  List<WorldPart> get lit => [
    for (final m in milestones)
      if (cleared >= m.levels) m.part,
  ];

  /// The next milestone; null when the world is fully restored.
  WorldMilestone? get next {
    for (final m in milestones) {
      if (cleared < m.levels) return m;
    }
    return null;
  }

  /// Levels still to clear for [next] (0 when restored).
  int get toNext => switch (next) {
    final m? => m.levels - cleared,
    null => 0,
  };

  /// One line for Home (brief §12.4): what is restored and how close the
  /// next visible change is, e.g. `REACTOR ONLINE · 5 LEVELS TO DISTRICT
  /// ONLINE`.
  String get status {
    String plain(String title) => title.replaceAll('!', '');
    final done = lit.isEmpty
        ? 'NO POWER YET'
        : plain(milestones[lit.length - 1].title);
    final m = next;
    if (m == null) return done;
    final levels = toNext == 1 ? '1 LEVEL' : '$toNext LEVELS';
    return '$done · $levels TO ${plain(m.title)}';
  }

  /// The milestone reached by going from [before] to this state, if any
  /// (the latest one when a single step crosses several).
  WorldMilestone? reachedSince(WorldPower before) {
    WorldMilestone? reached;
    for (final m in milestones) {
      if (before.cleared < m.levels && cleared >= m.levels) reached = m;
    }
    return reached;
  }

  @override
  bool operator ==(Object other) =>
      other is WorldPower && other.cleared == cleared;

  @override
  int get hashCode => cleared.hashCode;
}
