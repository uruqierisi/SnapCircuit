import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/economy/overcharge_config.dart';

/// A coin-priced pack of [count] boosters of one type.
final class StorePack {
  const StorePack({
    required this.id,
    required this.booster,
    required this.count,
    required this.price,
  });

  /// Stable id, part of each purchase's transaction id.
  final String id;
  final BoosterType booster;
  final int count;
  final int price;
}

/// Every economy number in one versioned, injectable object (GDD §8, §11,
/// §12). Values are the GDD v1.0 provisional defaults. Gameplay and UI read
/// them from here; no widget or rule hardcodes a price or reward.
final class EconomyConfig {
  const EconomyConfig({
    this.version = 2,
    this.startingCoins = 200,
    this.firstWinCoins = const [20, 30, 40],
    this.replayCoinsPerExtraStar = 10,
    this.maxLives = 5,
    this.lifeRegen = const Duration(minutes: 3),
    this.refillLivesCost = 150,
    this.extraMovesCount = 5,
    this.extraMovesCost = 75,
    this.freeUndosPerAttempt = 3,
    this.freeShufflesPerAttempt = 1,
    this.boosterCosts = const {
      BoosterType.hammer: 80,
      BoosterType.hint: 40,
      BoosterType.undo: 15,
      BoosterType.shuffle: 50,
      BoosterType.freeTurn: 25,
    },
    this.boosterUnlockLevels = const {
      BoosterType.undo: 3,
      BoosterType.hint: 5,
      BoosterType.freeTurn: 8,
      BoosterType.hammer: 12,
      BoosterType.shuffle: 15,
    },
    this.rewardedAdCoins = 30,
    this.dailyChallengeCoins = 60,
    this.dailyRewards = const [
      DailyCoins(30),
      DailyCoins(40),
      DailyBooster(BoosterType.hint),
      DailyCoins(60),
      DailyBooster(BoosterType.freeTurn),
      DailyBooster(BoosterType.hammer),
      DailyCoins(100),
    ],
    this.voltageWindowDays = 7,
    this.voltageBonusCoins = 50,
    this.storePacks = const [
      StorePack(id: 'undo3', booster: BoosterType.undo, count: 3, price: 40),
      StorePack(id: 'hint3', booster: BoosterType.hint, count: 3, price: 105),
      StorePack(
        id: 'freeturn3',
        booster: BoosterType.freeTurn,
        count: 3,
        price: 65,
      ),
      StorePack(
        id: 'hammer2',
        booster: BoosterType.hammer,
        count: 2,
        price: 145,
      ),
      StorePack(
        id: 'shuffle2',
        booster: BoosterType.shuffle,
        count: 2,
        price: 90,
      ),
    ],
    this.overcharge = OverchargeConfig.standard,
  });

  /// GDD v1.0 defaults; version 2 shortens life regeneration to 3 minutes
  /// (owner decision D-060).
  static const EconomyConfig standard = EconomyConfig();

  final int version;
  final int startingCoins;

  /// First-completion reward for 1, 2 and 3 stars.
  final List<int> firstWinCoins;
  final int replayCoinsPerExtraStar;
  final int maxLives;

  /// Time for one life to regenerate, offline included. A full refill from
  /// zero takes [maxLives] × [lifeRegen].
  final Duration lifeRegen;
  final int refillLivesCost;
  final int extraMovesCount;
  final int extraMovesCost;
  final int freeUndosPerAttempt;
  final int freeShufflesPerAttempt;
  final Map<BoosterType, int> boosterCosts;
  final Map<BoosterType, int> boosterUnlockLevels;
  final int rewardedAdCoins;
  final int dailyChallengeCoins;

  /// The 7-step daily reward cycle (GDD §14). Progress advances only on a
  /// claim, so a missed day never resets it.
  final List<DailyReward> dailyRewards;

  /// Voltage Streak (Phase 9, D-061): the days with a daily claim or a
  /// daily challenge win inside this rolling window light its bolts.
  final int voltageWindowDays;

  /// Paid when every day of the window is lit, at most once per window.
  final int voltageBonusCoins;

  /// Energy Store booster packs, coins only (Phase 8, D-059). Provisional:
  /// about 10 % below buying each use in a level.
  final List<StorePack> storePacks;

  /// OVERCHARGE win-streak grants (Phase 18F; disabled by default).
  final OverchargeConfig overcharge;

  /// Coins for a win with [stars] when the best previous result was
  /// [previousBest] stars (0 = never completed). Replays pay only for new
  /// stars (GDD §11).
  int winReward({required int stars, required int previousBest}) {
    RangeError.checkValueInInterval(stars, 1, 3, 'stars');
    RangeError.checkValueInInterval(previousBest, 0, 3, 'previousBest');
    if (previousBest == 0) return firstWinCoins[stars - 1];
    final gained = stars - previousBest;
    return gained > 0 ? gained * replayCoinsPerExtraStar : 0;
  }

  int boosterCost(BoosterType type) => boosterCosts[type] ?? 0;

  /// Whether [type] is available on campaign level [levelNumber].
  bool isBoosterUnlocked(BoosterType type, int levelNumber) =>
      levelNumber >= (boosterUnlockLevels[type] ?? 1);
}
