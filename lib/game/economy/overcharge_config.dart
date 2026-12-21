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
    this.introLevel = 6,
  });

  static const OverchargeConfig standard = OverchargeConfig();

  final bool grantsEnabled;

  /// Booster granted on reaching a stage (1…5) of each cycle.
  final Map<int, BoosterType> grants;
  final int dailyGrantCap;

  /// The first level whose victory shows the OVERCHARGE meter, and the
  /// number of cleared levels before Home shows it: a new player meets
  /// the core loop first (brief §15). The streak itself counts from the
  /// start, so nothing is lost by seeing it later.
  final int introLevel;

  /// Whether the meter is shown yet, after [cleared] levels.
  bool shows(int cleared) => cleared >= introLevel - 1;

  BoosterType? grantAt(int stage) => grants[stage];
}
