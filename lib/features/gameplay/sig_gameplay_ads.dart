import 'dart:async';

import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/features/ads/ad_flow.dart';
import 'package:snap_circuit/features/ads/ad_providers.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_boosters.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_flow.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/progression/player_ads.dart';
import 'package:snap_circuit/game/progression/player_boosters.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/shared/signature/sig_recovery_tile.dart';

/// Voluntary rewarded-ad recovery in a level (Phase 11, D-064; GDD
/// §16): +moves when out of moves, +1 life when out of lives. Offered
/// only while an ad is loaded; never required to continue.
mixin SigGameplayAds on SigGameplayBoosters {
  bool _watching = false;

  /// Whether the Out of Moves panel may offer an ad.
  bool get adMovesOffered =>
      ref.read(adConfigProvider).rewardedExtraMoves && rewardedAdOffered(ref);

  /// Whether the Out of Lives panel may offer an ad.
  bool get adLifeOffered =>
      ref.read(adConfigProvider).rewardedExtraLife && rewardedAdOffered(ref);

  Future<void> recoverWithAd() => _watch(
    allowed: () => stage == PlayStage.failure && !paused,
    reward: (token) => controller.act(
      (p, _, economy, now) => p.adExtraMoves(
        ref.read(adConfigProvider),
        economy,
        adToday(ref),
        token,
        nowMs: now,
      ),
    ),
  );

  Future<void> lifeFromAd() => _watch(
    allowed: () => stage == PlayStage.noLives,
    reward: (token) => ref
        .read(playerControllerProvider.notifier)
        .command(
          (p, _, economy, now) => p.adExtraLife(
            ref.read(adConfigProvider),
            economy,
            adToday(ref),
            token,
            nowMs: now,
          ),
        ),
  );

  Future<void> _watch({
    required bool Function() allowed,
    required RewardApplier reward,
  }) async {
    if (_watching || !allowed()) return;
    _watching = true;
    try {
      final result = await watchRewardedAd(ref, reward);
      if (!mounted) return;
      if (result == AdFlowResult.rewarded) {
        recovered();
        setState(() {});
      } else {
        note(adFlowMessage(result));
      }
    } finally {
      _watching = false;
    }
  }

  /// Out of Moves recovery (GDD §8): undo, Free Turn, +5 moves for coins,
  /// and +5 moves for a voluntary ad when one is loaded (GDD §16).
  List<SigRecovery> recoveryOptions(PlayerState player) {
    final campaign = ref.read(playCampaignProvider);
    final config = ref.read(economyConfigProvider);
    final s = player.active;
    if (campaign == null || s == null || stage != PlayStage.failure) {
      return const [];
    }
    final undo = player.access(BoosterType.undo, campaign, config);
    final free = player.access(BoosterType.freeTurn, campaign, config);
    String? badge(BoosterAccess a) => switch (a) {
      BoosterFree() => 'FREE',
      BoosterOwned(:final count) => '×$count',
      BoosterForCoins() || BoosterLocked() => null,
    };
    int? price(BoosterAccess a) => switch (a) {
      BoosterForCoins(:final cost) => cost,
      _ => null,
    };
    return [
      if (undo is! BoosterLocked)
        SigRecovery(
          label: 'UNDO',
          art: ArtAssets.reward('booster_${BoosterType.undo.code}'),
          badge: badge(undo),
          coins: price(undo),
          onPressed: undo.usable && s.canUndo
              ? () => recoverWith(BoosterType.undo)
              : null,
        ),
      if (free is! BoosterLocked)
        SigRecovery(
          label: 'FREE TURN',
          art: ArtAssets.reward('booster_${BoosterType.freeTurn.code}'),
          badge: badge(free),
          coins: price(free),
          onPressed: free.usable
              ? () => recoverWith(BoosterType.freeTurn)
              : null,
        ),
      SigRecovery(
        label: '+${config.extraMovesCount} MOVES',
        coins: config.extraMovesCost,
        onPressed: player.wallet.balance >= config.extraMovesCost
            ? () => recoverWith(null)
            : null,
      ),
      if (adMovesOffered)
        SigRecovery(
          label: 'AD · +${config.extraMovesCount}',
          onPressed: () => unawaited(recoverWithAd()),
        ),
    ];
  }
}
