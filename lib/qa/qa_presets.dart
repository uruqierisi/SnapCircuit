import 'package:snap_circuit/game/boosters/booster_inventory.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/energy/energy_kind.dart';
import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/overcharge_state.dart';
import 'package:snap_circuit/game/progression/player_celebrations.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/progression/world_power.dart';

/// One starting point of the internal QA build (Phase 18F, brief §24):
/// a save the QA launcher writes into its own folder before the real game
/// starts. Never part of the release (only `lib/qa/qa_main.dart` uses it).
final class QaPreset {
  const QaPreset(this.group, this.title, this.build);

  final String group;
  final String title;

  /// The save, given the current time.
  final PlayerState Function(int nowMs) build;

  /// Coins and boosters of every seeded player, so QA can try every
  /// booster without buying (QA build only).
  static const int coins = 5000;
  static const int boosters = 9;

  /// A player at [level] with 1–3 stars on every earlier level, paid as
  /// first clears, and [streak] OVERCHARGE wins.
  static PlayerState at(int level, int nowMs, {int streak = 0}) {
    final base = PlayerState.initial(EconomyConfig.standard, nowMs: nowMs);
    final stars = {
      for (var n = 1; n < level; n++) CampaignStructure.levelId(n): 1 + n % 3,
    };
    return base.copyWith(
      progress: ProgressState(
        unlockedLevel: level,
        bestStars: stars,
        rewardedStars: stars,
      ),
      wallet: Wallet(balance: coins),
      inventory: BoosterInventory({
        for (final type in BoosterType.values) type: boosters,
      }),
      overcharge: OverchargeState(streak: streak, best: streak),
    );
  }

  /// [player] with every milestone it has already passed marked as
  /// presented, as for a player who reached that level by playing: the
  /// game then opens on Home instead of replaying every device discovery
  /// and sector card at once. Milestones still ahead stay pending.
  static PlayerState presented(PlayerState player, Campaign campaign) =>
      player.markCelebrated(
        player.pendingCelebrations(campaign, EventConfig.standard),
      );

  static final List<QaPreset> all = [
    QaPreset(
      'Player',
      'Fresh player (empty save)',
      (now) => PlayerState.initial(EconomyConfig.standard, nowMs: now),
    ),
    for (final level in const [6, 12, 30, 72, 150, 420])
      QaPreset('Campaign', 'Level $level', (now) => at(level, now)),
    for (final kind in EnergyKind.values)
      QaPreset(
        'Energy identities',
        '${kind.label}: level ${_firstLevel(kind)}',
        (now) => at(_firstLevel(kind), now),
      ),
    for (final streak in const [0, 2, 4, 5, 9])
      QaPreset(
        'OVERCHARGE streak',
        'Level 50 with streak $streak',
        (now) => at(50, now, streak: streak),
      ),
    for (final m in WorldPower.milestones)
      QaPreset(
        'Living World',
        '${m.levels - 1} cleared, next: ${m.title}',
        (now) => at(m.levels, now),
      ),
  ];

  /// The level where [kind] first appears (a discovery level at 21+).
  static int _firstLevel(EnergyKind kind) =>
      kind.unlockLevel <= 1 ? 1 : kind.unlockLevel;
}
