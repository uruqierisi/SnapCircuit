import 'package:snap_circuit/game/ads/ad_config.dart';
import 'package:snap_circuit/game/ads/power_charge.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/progression/player_rewards.dart';
import 'package:snap_circuit/game/progression/player_state.dart';

/// POWER CHARGE rules on the player (Phase 18E, D-094). Rewards are paid
/// only for a **verified completion token** from the ad service, each
/// token once; the payment, the token and the chamber count change in one
/// state, saved together. Closing a video early pays nothing.
extension PlayerPowerCharge on PlayerState {
  PowerChargeStatus powerChargeStatus(AdConfig config, int today) {
    final chambers = config.powerCharge.chambers;
    final watched = ads.watchedOn(today);
    return PowerChargeStatus(
      charged: watched < chambers ? watched : chambers,
      chambers: chambers,
    );
  }

  /// Whether Power Charge is offered at all (an ad provider is still
  /// required; the caller checks that).
  bool powerChargeOn(AdConfig config) =>
      config.enabled && config.powerCharge.enabled;

  /// Charges the next chamber and pays its rewards for completed ad
  /// [token]. Refused for a token already paid, when every chamber is
  /// charged, or when the event is off.
  PlayerOutcome claimPowerCharge(
    AdConfig config,
    EconomyConfig economy,
    int today,
    String token, {
    required int nowMs,
  }) {
    if (ads.used(token)) {
      return const PlayerRejected(PlayerRejection.adRewardUsed);
    }
    final status = powerChargeStatus(config, today);
    final index = status.next;
    if (!powerChargeOn(config) || index == null) {
      return const PlayerRejected(PlayerRejection.adUnavailable);
    }
    var paid = this;
    final rewards = config.powerCharge.milestones[index];
    for (var i = 0; i < rewards.length; i++) {
      paid = paid.grant(
        rewards[i],
        'charge:$token:$i',
        CoinReason.rewardedAd,
        economy,
        nowMs,
      );
    }
    return PlayerUpdated(
      paid.copyWith(
        ads: paid.ads.copyWith(
          day: today,
          watched: status.charged + 1,
          tokens: paid.ads.tokensWith(token, today),
          lastRewardedMs: nowMs,
        ),
      ),
    );
  }

  /// Whether Power Charge should open by itself now: at a natural break,
  /// after [roundsWon] campaign wins this session, at most once a local
  /// day, and only while chambers remain.
  bool powerChargeDue(AdConfig config, int today, {required int roundsWon}) =>
      powerChargeOn(config) &&
      roundsWon >= config.powerCharge.autoAfterRounds &&
      ads.presentedDay != today &&
      !powerChargeStatus(config, today).complete;

  /// Records that Power Charge opened by itself today (dismissing it
  /// keeps it closed until tomorrow; Home still reopens it).
  PlayerState markPowerChargePresented(int today) =>
      copyWith(ads: ads.copyWith(presentedDay: today));
}
