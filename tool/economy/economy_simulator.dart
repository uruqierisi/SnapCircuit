import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/generation/seeded_random.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/levels/difficulty.dart';

/// A kind of player, as behaviour probabilities (Phase 8, D-059).
final class Archetype {
  const Archetype({
    required this.name,
    required this.skill,
    required this.boosterAppetite,
    required this.recoverRate,
    required this.refills,
    required this.reserve,
    required this.minutesPerAttempt,
    required this.minutesPerDay,
  });

  final String name;

  /// 0..1: lowers failure odds and raises stars.
  final double skill;

  /// 0..1: how often an unlocked booster is wanted in an attempt.
  final double boosterAppetite;

  /// 0..1: how often Out of Moves is rescued with +5 moves (if affordable).
  final double recoverRate;

  /// Buys a lives refill at 0 lives when affordable (else waits).
  final bool refills;

  /// Coins the player keeps back: never spends below this.
  final int reserve;
  final int minutesPerAttempt;

  /// Play time per calendar day (for daily rewards and waiting).
  final int minutesPerDay;

  static const List<Archetype> standard = [
    Archetype(
      name: 'Expert, no boosters',
      skill: 0.95,
      boosterAppetite: 0,
      recoverRate: 0,
      refills: false,
      reserve: 0,
      minutesPerAttempt: 2,
      minutesPerDay: 30,
    ),
    Archetype(
      name: 'Average',
      skill: 0.7,
      boosterAppetite: 0.25,
      recoverRate: 0.4,
      refills: false,
      reserve: 50,
      minutesPerAttempt: 3,
      minutesPerDay: 25,
    ),
    Archetype(
      name: 'Booster lover',
      skill: 0.6,
      boosterAppetite: 0.7,
      recoverRate: 0.7,
      refills: true,
      reserve: 0,
      minutesPerAttempt: 3,
      minutesPerDay: 40,
    ),
    Archetype(
      name: 'Struggling',
      skill: 0.35,
      boosterAppetite: 0.4,
      recoverRate: 0.5,
      refills: true,
      reserve: 25,
      minutesPerAttempt: 4,
      minutesPerDay: 20,
    ),
  ];
}

/// Totals at a checkpoint level (Phase 16 long-term audit).
typedef Snapshot = ({
  int coins,
  int earned,
  int spent,
  int boostersUsed,
  int boostersStarved,
  int livesLost,
  int refills,
  int waitMinutes,
  int days,
  int stars,
});

/// One simulated playthrough of the campaign.
final class SimulationRun {
  int coins = 0;
  int minCoins = 0;
  int maxCoins = 0;
  final Map<String, int> earned = {};
  final Map<String, int> spent = {};
  int boostersUsed = 0;
  int boostersWanted = 0;

  /// Wanted a booster but could not pay without going below the reserve.
  int boostersStarved = 0;
  int livesLost = 0;
  int refills = 0;
  int extraMoves = 0;
  int waitMinutes = 0;
  int playMinutes = 0;
  int days = 1;
  int stars = 0;

  /// Balance after each tenth level.
  final List<int> checkpoints = [];

  /// Full state after each of the simulator's checkpoint levels.
  final Map<int, Snapshot> snapshots = {};

  int get totalEarned => earned.values.fold(0, (a, b) => a + b);
  int get totalSpent => spent.values.fold(0, (a, b) => a + b);
}

/// Plays [archetype] through [campaign] under [config]. Deterministic
/// for a [seed]. The economics follow the shipped rules (prices, free
/// allowances, inventory first, rewards for new stars only, life
/// regeneration); puzzle solving is a probability per difficulty.
final class EconomySimulator {
  EconomySimulator(
    Campaign campaign,
    this.config, {
    this.dailyRewards = const [],
    this.dailyChallengeWinRate = 0,
    this.checkpointLevels = const {},
    this.levelBonus,
    this.dailyBonus = 0,
  }) : levels = [
         for (final l in campaign.levels)
           (number: l.number, difficulty: l.difficulty),
       ];

  /// A campaign given only as level numbers and difficulty classes (the
  /// 10,000-level audit, Phase 16): all the simulation needs.
  EconomySimulator.schedule(
    this.levels,
    this.config, {
    this.dailyRewards = const [],
    this.dailyChallengeWinRate = 0,
    this.checkpointLevels = const {},
    this.levelBonus,
    this.dailyBonus = 0,
  });

  final List<({int number, Difficulty difficulty})> levels;

  /// Extra levels after which a full snapshot is recorded.
  final Set<int> checkpointLevels;
  final EconomyConfig config;

  /// Coins credited on each new day, cycling (Phase 9 daily rewards).
  final List<int> dailyRewards;

  /// Chance per day that the player wins the daily challenge.
  final double dailyChallengeWinRate;

  /// Coin value credited after a level's first win (Phase 17 Journey
  /// Rewards, boosters valued at their price); null for none.
  final int Function(int level)? levelBonus;

  /// Expected coin value credited each new day (Phase 17 Power Spin).
  final int dailyBonus;

  /// How often each booster is the one wanted (Undo most, Hammer least).
  static const Map<BoosterType, double> appeal = {
    BoosterType.undo: 0.6,
    BoosterType.hint: 0.35,
    BoosterType.freeTurn: 0.25,
    BoosterType.hammer: 0.12,
    BoosterType.shuffle: 0.15,
  };

  static double baseFailure(Difficulty d) => switch (d) {
    Difficulty.tutorial => 0.02,
    Difficulty.easy => 0.1,
    Difficulty.medium => 0.2,
    Difficulty.hard => 0.32,
    Difficulty.advanced => 0.42,
    Difficulty.expert => 0.5,
  };

  SimulationRun run(Archetype a, int seed) {
    final rng = SeededRandom(seed);
    double roll() => rng.nextUint32() / 4294967296.0;
    final r = SimulationRun()..coins = config.startingCoins;
    r.minCoins = r.maxCoins = r.coins;
    var lives = config.maxLives;
    var clock = 0;
    var regenFrom = 0;
    var dayIndex = 0;

    void credit(String why, int n) {
      r.coins += n;
      r.earned[why] = (r.earned[why] ?? 0) + n;
      if (r.coins > r.maxCoins) r.maxCoins = r.coins;
    }

    bool pay(String why, int n) {
      if (r.coins - n < a.reserve) return false;
      r.coins -= n;
      r.spent[why] = (r.spent[why] ?? 0) + n;
      if (r.coins < r.minCoins) r.minCoins = r.coins;
      return true;
    }

    void advance(int minutes) {
      clock += minutes;
      final step = config.lifeRegen.inMinutes;
      while (lives < config.maxLives && clock - regenFrom >= step) {
        lives++;
        regenFrom += step;
      }
      final day = clock ~/ a.minutesPerDay;
      while (dayIndex < day) {
        dayIndex++;
        r.days++;
        if (dailyRewards.isNotEmpty) {
          credit('daily', dailyRewards[(dayIndex - 1) % dailyRewards.length]);
        }
        if (roll() < dailyChallengeWinRate) {
          credit('challenge', config.dailyChallengeCoins);
        }
        if (dailyBonus > 0) credit('power spin', dailyBonus);
      }
    }

    for (final level in levels) {
      final fail = baseFailure(level.difficulty) * (1.6 - a.skill);
      var won = false;
      while (!won) {
        if (lives == 0) {
          if (a.refills && pay('refill', config.refillLivesCost)) {
            r.refills++;
            lives = config.maxLives;
          } else {
            final wait = config.lifeRegen.inMinutes - (clock - regenFrom);
            r.waitMinutes += wait;
            advance(wait);
          }
          continue;
        }
        var odds = fail;
        var undos = 0;
        var shuffles = 0;
        for (final b in BoosterType.values) {
          if (!config.isBoosterUnlocked(b, level.number)) continue;
          if (roll() >= a.boosterAppetite * (appeal[b] ?? 0)) continue;
          r.boostersWanted++;
          final free = switch (b) {
            BoosterType.undo => undos++ < config.freeUndosPerAttempt,
            BoosterType.shuffle => shuffles++ < config.freeShufflesPerAttempt,
            _ => false,
          };
          if (free || pay('booster ${b.code}', config.boosterCost(b))) {
            r.boostersUsed++;
            odds -= b == BoosterType.hint || b == BoosterType.hammer
                ? 0.1
                : 0.05;
          } else {
            r.boostersStarved++;
          }
        }
        r.playMinutes += a.minutesPerAttempt;
        advance(a.minutesPerAttempt);
        if (roll() < odds.clamp(0.0, 1.0)) {
          final rescued =
              roll() < a.recoverRate &&
              pay('extra moves', config.extraMovesCost);
          if (rescued) r.extraMoves++;
          if (!rescued || roll() < odds / 2) {
            if (lives == config.maxLives) regenFrom = clock;
            lives--;
            r.livesLost++;
            continue;
          }
        }
        won = true;
        final stars = _stars(roll(), a.skill, level.difficulty);
        r.stars += stars;
        credit('level reward', config.winReward(stars: stars, previousBest: 0));
      }
      if (levelBonus?.call(level.number) case final bonus? when bonus > 0) {
        credit('journey', bonus);
      }
      if (level.number % 10 == 0) r.checkpoints.add(r.coins);
      if (checkpointLevels.contains(level.number)) {
        r.snapshots[level.number] = (
          coins: r.coins,
          earned: r.totalEarned,
          spent: r.totalSpent,
          boostersUsed: r.boostersUsed,
          boostersStarved: r.boostersStarved,
          livesLost: r.livesLost,
          refills: r.refills,
          waitMinutes: r.waitMinutes,
          days: r.days,
          stars: r.stars,
        );
      }
    }
    return r;
  }

  static int _stars(double x, double skill, Difficulty d) {
    final ease = 1 - d.index * 0.07;
    if (x < skill * ease) return 3;
    if (x < (skill + 0.25) * ease) return 2;
    return 1;
  }
}
