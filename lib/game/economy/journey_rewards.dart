import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/game/progression/device_unlocks.dart';

/// How prominent a Journey Rewards node is; drives its look and size.
enum JourneyTier {
  /// Every 10 levels: a small coin reward.
  checkpoint,

  /// Every 50 levels: a booster.
  booster,

  /// Every 100 levels (a campaign sector): coins and a Hint.
  sector,

  /// Every 500 levels (a world): the largest reward.
  world,
}

/// One Journey Rewards node (Phase 17, D-072): completing [level] makes
/// [contents] claimable once. [device] is the expansion device that the
/// same level collects, shown on the node (it is collected by progress,
/// never by claiming).
final class JourneyReward {
  const JourneyReward({
    required this.level,
    required this.tier,
    required this.contents,
    this.device,
  });

  final int level;
  final JourneyTier tier;

  /// Paid in order on claim; a booster that would overflow the inventory
  /// is paid as its coin price instead (never lost).
  final List<DailyReward> contents;
  final DeviceModel? device;

  int get coins =>
      contents.fold(0, (sum, r) => sum + (r is DailyCoins ? r.amount : 0));
}

/// The Journey Rewards track: a node every [interval] levels, computed on
/// demand (never a 1,000-entry list), with versioned amounts. Values are
/// provisional and validated by `tool/simulate_economy_10000.dart`
/// (docs/PHASE17_ECONOMY_REPORT.md).
final class JourneyRewards {
  const JourneyRewards({
    this.version = 1,
    this.interval = 10,
    this.checkpointCoins = 10,
    this.boosterEvery = 50,
    this.boosterCoins = 10,
    this.sectorEvery = 100,
    this.sectorCoins = 60,
    this.worldEvery = 500,
    this.worldCoins = 150,
    this.boosterCycle = const [
      BoosterType.undo,
      BoosterType.hint,
      BoosterType.freeTurn,
      BoosterType.shuffle,
      BoosterType.hammer,
    ],
  });

  static const JourneyRewards standard = JourneyRewards();

  final int version;
  final int interval;
  final int checkpointCoins;
  final int boosterEvery;
  final int boosterCoins;
  final int sectorEvery;
  final int sectorCoins;
  final int worldEvery;
  final int worldCoins;

  /// Boosters paid at successive [boosterEvery] nodes.
  final List<BoosterType> boosterCycle;

  bool isNode(int level) => level >= interval && level % interval == 0;

  /// The node at [level], or null when [level] holds none.
  JourneyReward? at(int level) {
    if (!isNode(level)) return null;
    final device = DeviceUnlocks.expansionAt(level);
    if (level % worldEvery == 0) {
      return JourneyReward(
        level: level,
        tier: JourneyTier.world,
        device: device,
        contents: [
          DailyCoins(worldCoins),
          const DailyBooster(BoosterType.hammer),
          const DailyBooster(BoosterType.freeTurn),
        ],
      );
    }
    if (level % sectorEvery == 0) {
      return JourneyReward(
        level: level,
        tier: JourneyTier.sector,
        device: device,
        contents: [
          DailyCoins(sectorCoins),
          const DailyBooster(BoosterType.hint),
        ],
      );
    }
    if (level % boosterEvery == 0) {
      final booster =
          boosterCycle[(level ~/ boosterEvery - 1) % boosterCycle.length];
      return JourneyReward(
        level: level,
        tier: JourneyTier.booster,
        device: device,
        contents: [DailyCoins(boosterCoins), DailyBooster(booster)],
      );
    }
    return JourneyReward(
      level: level,
      tier: JourneyTier.checkpoint,
      device: device,
      contents: [DailyCoins(checkpointCoins)],
    );
  }

  /// The first node at or after [level].
  int nodeFrom(int level) {
    if (level <= interval) return interval;
    return ((level + interval - 1) ~/ interval) * interval;
  }

  /// The next major node (a sector, a world or a new device) strictly
  /// after [level], up to [last]; null when none is left.
  JourneyReward? nextMajor(int level, {required int last}) {
    for (var l = nodeFrom(level + 1); l <= last; l += interval) {
      final node = at(l);
      if (node != null && node.tier.index >= JourneyTier.sector.index) {
        return node;
      }
      if (node?.device != null) return node;
    }
    return null;
  }
}
