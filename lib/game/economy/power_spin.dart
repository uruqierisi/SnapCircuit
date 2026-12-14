import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/events/energy_crate.dart';

/// What a Power Spin section pays.
sealed class SpinPrize {
  const SpinPrize();
}

/// Coins or a booster, paid like a daily reward.
final class SpinGift extends SpinPrize {
  const SpinGift(this.reward);
  final DailyReward reward;
}

/// Lives refilled to the maximum; when they are already full, the player
/// gets [coinsIfFull] coins instead (stated in the rules).
final class SpinLives extends SpinPrize {
  const SpinLives({required this.coinsIfFull});
  final int coinsIfFull;
}

/// An Energy Crate with fixed, published contents, opened at once.
final class SpinCrate extends SpinPrize {
  const SpinCrate(this.crate);
  final EnergyCrate crate;
}

/// One of the wheel's sections and its relative [weight].
final class SpinSection {
  const SpinSection(this.prize, this.weight);
  final SpinPrize prize;
  final int weight;
}

/// The Daily Power Spin (Phase 17, D-072): one free spin per local day,
/// eight sections, every spin pays an in-game reward. No purchased spins,
/// no stakes, no ads, no cash value. Probabilities are published in the
/// app ([chance]). Provisional values, validated by the economy report.
final class PowerSpinConfig {
  const PowerSpinConfig({
    this.version = 1,
    this.sections = const [
      SpinSection(SpinGift(DailyCoins(40)), 25),
      SpinSection(SpinGift(DailyBooster(BoosterType.hint)), 15),
      SpinSection(SpinGift(DailyBooster(BoosterType.undo)), 15),
      SpinSection(SpinLives(coinsIfFull: 40), 10),
      SpinSection(SpinGift(DailyBooster(BoosterType.shuffle)), 12),
      SpinSection(SpinGift(DailyBooster(BoosterType.freeTurn)), 8),
      SpinSection(SpinGift(DailyBooster(BoosterType.hammer)), 10),
      SpinSection(
        SpinCrate(
          EnergyCrate(CrateTier.charge, [
            DailyCoins(60),
            DailyBooster(BoosterType.hint),
          ]),
        ),
        5,
      ),
    ],
  });

  static const PowerSpinConfig standard = PowerSpinConfig();

  final int version;
  final List<SpinSection> sections;

  int get totalWeight => sections.fold(0, (sum, s) => sum + s.weight);

  /// Probability of section [index], 0…1.
  double chance(int index) => sections[index].weight / totalWeight;

  /// The section a uniform draw [roll] in `0 ≤ roll < totalWeight` lands
  /// on.
  int sectionFor(int roll) {
    RangeError.checkValueInInterval(roll, 0, totalWeight - 1, 'roll');
    var left = roll;
    for (final (i, s) in sections.indexed) {
      if (left < s.weight) return i;
      left -= s.weight;
    }
    throw StateError('unreachable');
  }
}
