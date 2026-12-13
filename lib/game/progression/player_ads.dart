import 'package:snap_circuit/game/ads/ad_config.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/progression/player_rewards.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/game/state/session_phase.dart';

/// Where Watch & Earn stands on a local day.
typedef WatchEarnStatus = ({
  int watched,
  int max,

  /// The next reward, or null when today's are used up.
  DailyReward? next,
});

/// Rewarded-ad rewards and interstitial pacing (Phase 11, D-064; GDD
/// §16). A reward is applied only for a **verified completion token**
/// from the ad service; each token pays once (a duplicated callback is
/// refused), and the payment, the token and the counters are one state,
/// saved together. No campaign progress ever needs an ad.
extension PlayerAds on PlayerState {
  WatchEarnStatus watchEarnStatus(AdConfig config, int today) {
    final watched = ads.watchedOn(today);
    final max = config.watchEarnDailyMax;
    return (
      watched: watched,
      max: max,
      next: config.enabled && watched < max
          ? config.watchEarnRewards[watched]
          : null,
    );
  }

  PlayerRejected? _refuse(String token) => ads.used(token)
      ? const PlayerRejected(PlayerRejection.adRewardUsed)
      : null;

  PlayerState _rewarded(String token, int today, int nowMs) => copyWith(
    ads: ads.copyWith(
      tokens: ads.tokensWith(token, today),
      lastRewardedMs: nowMs,
    ),
  );

  /// Pays today's next Watch & Earn reward for completed ad [token].
  PlayerOutcome claimWatchReward(
    AdConfig config,
    EconomyConfig economy,
    int today,
    String token, {
    required int nowMs,
  }) {
    if (_refuse(token) case final refused?) return refused;
    final status = watchEarnStatus(config, today);
    final reward = status.next;
    if (reward == null) {
      return const PlayerRejected(PlayerRejection.adUnavailable);
    }
    final paid = grant(
      reward,
      'ad:$token',
      CoinReason.rewardedAd,
      economy,
      nowMs,
    )._rewarded(token, today, nowMs);
    return PlayerUpdated(
      paid.copyWith(
        ads: paid.ads.copyWith(day: today, watched: status.watched + 1),
      ),
    );
  }

  /// Out of Moves recovery by rewarded ad: the same extra moves as the
  /// coin purchase, free, for completed ad [token].
  PlayerOutcome adExtraMoves(
    AdConfig config,
    EconomyConfig economy,
    int today,
    String token, {
    required int nowMs,
  }) {
    if (_refuse(token) case final refused?) return refused;
    final session = active;
    if (!config.enabled ||
        !config.rewardedExtraMoves ||
        session == null ||
        session.phase is! OutOfMoves) {
      return const PlayerRejected(PlayerRejection.adUnavailable);
    }
    final granted = session.grantMoves(economy.extraMovesCount);
    if (granted is! SessionAccepted) {
      return const PlayerRejected(PlayerRejection.adUnavailable);
    }
    return PlayerUpdated(
      copyWith(active: granted.session)._rewarded(token, today, nowMs),
    );
  }

  /// Out of Lives recovery by rewarded ad: one life, for completed ad
  /// [token]. Refused when lives are already full.
  PlayerOutcome adExtraLife(
    AdConfig config,
    EconomyConfig economy,
    int today,
    String token, {
    required int nowMs,
  }) {
    if (_refuse(token) case final refused?) return refused;
    final lives = this.lives.refresh(
      nowMs: nowMs,
      max: economy.maxLives,
      regen: economy.lifeRegen,
    );
    if (!config.enabled ||
        !config.rewardedExtraLife ||
        lives.count >= economy.maxLives) {
      return const PlayerRejected(PlayerRejection.adUnavailable);
    }
    return PlayerUpdated(
      copyWith(lives: lives.gainOne(max: economy.maxLives))
          ._rewarded(token, today, nowMs),
    );
  }

  /// Counts a completed level towards interstitial pacing.
  PlayerState countAdCompletion() =>
      copyWith(ads: ads.copyWith(completions: ads.completions + 1));

  /// Records an interstitial that was actually shown.
  PlayerState recordInterstitial(int nowMs) =>
      copyWith(ads: ads.copyWith(lastInterstitialMs: nowMs, completions: 0));
}
