import 'package:snap_circuit/game/boosters/booster_type.dart';

/// OVERCHARGE booster grants. Release configuration (Phase 18F.1 §11,
/// owner-approved Option B of docs/PHASE18F_OVERCHARGE_ECONOMY.md): one
/// Hint when a qualifying five-win streak is reached, at most one such
/// Hint per local calendar day. No Free Turn at three wins (Option A is
/// not enabled), no new currency, no paid streak protection.
final class OverchargeConfig {
  const OverchargeConfig({
    this.grantsEnabled = true,
    this.grants = const {5: BoosterType.hint},
    this.dailyGrantCap = 1,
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
