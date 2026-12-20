import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';

/// POWER CHARGE (Phase 18E, owner brief §10; D-094): the optional daily
/// rewarded-video event. Each completed video charges one chamber of the
/// generator and pays that milestone's rewards. It is the presentation of
/// the voluntary daily rewarded placement (it supersedes the Phase 11
/// Watch & Earn sheet), so it shares its daily counter, token ledger and
/// exactly-once rules: there is still at most one placement of three
/// voluntary videos a day. Provisional defaults; balance here only.
final class PowerChargeConfig {
  const PowerChargeConfig({
    this.enabled = true,
    this.milestones = const [
      [DailyCoins(15)],
      [DailyCoins(25)],
      [DailyCoins(40), DailyBooster(BoosterType.hint)],
    ],
    this.autoAfterRounds = 3,
  });

  /// Off: Home shows the Watch & Earn entry instead, and nothing opens
  /// by itself.
  final bool enabled;

  /// The rewards of each chamber, in order (owner brief: 15 coins, 25
  /// coins, then 40 coins and a Hint; 80 coins and a Hint a day).
  final List<List<DailyReward>> milestones;

  /// Campaign levels won in this app session before Power Charge may
  /// open by itself at a natural break (at most once a local day).
  final int autoAfterRounds;

  int get chambers => milestones.length;

  /// Coins a player can collect in one day.
  int get dailyCoins => [
    for (final m in milestones)
      for (final r in m)
        if (r case DailyCoins(:final amount)) amount,
  ].fold(0, (a, b) => a + b);

  static const PowerChargeConfig standard = PowerChargeConfig();
}

/// Where Power Charge stands on a local day.
final class PowerChargeStatus {
  const PowerChargeStatus({required this.charged, required this.chambers});

  /// Chambers charged today (videos completed and paid).
  final int charged;
  final int chambers;

  bool get complete => charged >= chambers;

  /// Chambers still to charge today.
  int get remaining => complete ? 0 : chambers - charged;

  /// Index of the next chamber, or null when all are charged.
  int? get next => complete ? null : charged;
}
