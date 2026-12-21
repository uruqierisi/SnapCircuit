import 'package:snap_circuit/game/boosters/booster_type.dart';

/// OVERCHARGE booster grants (Phase 18F, brief §11.2). The proposal is a
/// Free Turn at the third and a Hint at the fifth consecutive qualifying
/// win, at most [dailyGrantCap] grants a day. [grantsEnabled] gates them
/// until the economy evaluation (docs/PHASE18F_OVERCHARGE_ECONOMY.md)
/// supports enabling them; the visual streak runs either way.
final class OverchargeConfig {
  const OverchargeConfig({
    this.grantsEnabled = false,
    this.grants = const {3: BoosterType.freeTurn, 5: BoosterType.hint},
    this.dailyGrantCap = 2,
  });

  static const OverchargeConfig standard = OverchargeConfig();

  final bool grantsEnabled;

  /// Booster granted on reaching a stage (1…5) of each cycle.
  final Map<int, BoosterType> grants;
  final int dailyGrantCap;

  BoosterType? grantAt(int stage) => grants[stage];
}
