import 'package:snap_circuit/game/boosters/booster_type.dart';

/// Every economy number in one versioned, injectable object (GDD §8, §11,
/// §12). Values are the GDD v1.0 provisional defaults. Gameplay and UI read
/// them from here; no widget or rule hardcodes a price or reward.
final class EconomyConfig {
  const EconomyConfig({
    this.version = 1,
    this.startingCoins = 200,
    this.firstWinCoins = const [20, 30, 40],
    this.replayCoinsPerExtraStar = 10,
    this.maxLives = 5,
    this.lifeRegen = const Duration(minutes: 30),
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
  });

  /// GDD v1.0 defaults.
  static const EconomyConfig standard = EconomyConfig();

  final int version;
  final int startingCoins;

  /// First-completion reward for 1, 2 and 3 stars.
  final List<int> firstWinCoins;
  final int replayCoinsPerExtraStar;
  final int maxLives;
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
