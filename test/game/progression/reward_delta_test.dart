import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/progression/player_rewards.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';

/// Phase 18B: reward screens present what the save changed, not the
/// nominal contents.
void main() {
  const config = EconomyConfig.standard;
  final start = PlayerState.initial(config, nowMs: 0);

  test('coins and boosters received, in a stable order', () {
    final after = start
        .grant(
          const DailyBooster(BoosterType.hammer),
          'a',
          CoinReason.eventReward,
          config,
          0,
        )
        .grant(const DailyCoins(120), 'b', CoinReason.eventReward, config, 0);
    final d = RewardDelta.between(start, after);
    expect(d.coins, 120);
    expect(d.gains.map((l) => l.runtimeType), [CoinsLine, BoosterLine]);
    expect((d.gains[1] as BoosterLine).booster, BoosterType.hammer);
    expect(d.spent, 0);
  });

  test('aggregates many grants (Claim All) exactly', () {
    var after = start;
    for (var i = 0; i < 26; i++) {
      after = after.grant(
        i.isEven ? const DailyCoins(10) : const DailyBooster(BoosterType.hint),
        'r$i',
        CoinReason.eventReward,
        config,
        0,
      );
    }
    final d = RewardDelta.between(start, after);
    expect(d.coins, after.wallet.balance - start.wallet.balance);
    expect(
      d.boosters[BoosterType.hint],
      after.inventory.count(BoosterType.hint),
    );
  });

  test('spending is not a gain', () {
    final d = RewardDelta(coins: -80, boosters: {BoosterType.hammer: 1});
    expect(d.spent, 80);
    expect(d.gains, hasLength(1));
    expect(d.isEmpty, isFalse);
    expect(RewardDelta().isEmpty, isTrue);
  });
}
