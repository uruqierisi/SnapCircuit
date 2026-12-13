import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/features/ads/ad_providers.dart';
import 'package:snap_circuit/features/analytics/analytics_providers.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/purchases/purchase_providers.dart';
import 'package:snap_circuit/game/ads/interstitial_policy.dart';
import 'package:snap_circuit/game/progression/player_ads.dart';
import 'package:snap_circuit/game/progression/player_purchases.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/services/ads/ad_service.dart';

/// Applies and saves the reward for a completed ad's token.
typedef RewardApplier = FutureOr<PlayerOutcome?> Function(String token);

/// How a voluntary rewarded ad ended, from the player's side.
enum AdFlowResult { rewarded, noReward, unavailable, refused }

/// The short notice for [result]; none after a reward.
String? adFlowMessage(AdFlowResult result) => switch (result) {
  AdFlowResult.rewarded => null,
  AdFlowResult.noReward => 'AD CLOSED EARLY · NO REWARD',
  AdFlowResult.unavailable => 'NO AD AVAILABLE RIGHT NOW',
  AdFlowResult.refused => 'REWARD ALREADY COLLECTED',
};

/// Shows a rewarded ad and, only for a completed view, hands its token
/// to [reward], which applies and saves the reward (Phase 11, D-064).
/// A cancelled, interrupted or failed view pays nothing; the next ad
/// starts loading either way.
Future<AdFlowResult> watchRewardedAd(
  WidgetRef ref,
  RewardApplier reward,
) async {
  final service = ref.read(adServiceProvider);
  if (!service.isReady(AdKind.rewarded)) {
    unawaited(service.load(AdKind.rewarded));
    return AdFlowResult.unavailable;
  }
  track(ref, 'ad_offer_accepted', const {'kind': 'rewarded'});
  final result = await service.show(AdKind.rewarded);
  unawaited(service.load(AdKind.rewarded));
  track(ref, 'ad_result', {
    'kind': 'rewarded',
    'completed': result is AdCompleted,
  });
  return switch (result) {
    AdCompleted(:final token) =>
      await reward(token) is PlayerUpdated
          ? AdFlowResult.rewarded
          : AdFlowResult.refused,
    AdCancelled() || AdInterrupted() => AdFlowResult.noReward,
    AdFailed() => AdFlowResult.unavailable,
  };
}

/// Whether a rewarded ad can be offered now (a live provider with one
/// loaded). Without a provider, placements stay hidden.
bool rewardedAdOffered(WidgetRef ref) {
  final service = ref.read(adServiceProvider);
  return ref.read(adConfigProvider).enabled &&
      service.isLive &&
      service.isReady(AdKind.rewarded);
}

/// At a natural break after a completed campaign level (before the next
/// one starts), shows an interstitial if [InterstitialPolicy] allows it
/// and one is loaded. Returns whether one was shown. Never blocks: with
/// no ad, it returns at once.
Future<bool> interstitialAtBreak(
  WidgetRef ref, {
  required int completedLevel,
}) async {
  final service = ref.read(adServiceProvider);
  final player = ref.read(playerControllerProvider).value?.player;
  if (player == null ||
      !service.isLive ||
      player.adsRemoved(ref.read(purchaseCatalogProvider))) {
    return false;
  }
  final session = ref.read(adSessionProvider);
  final verdict = InterstitialPolicy.decide(
    ref.read(adConfigProvider),
    player.ads,
    nowMs: ref.read(clockProvider)(),
    completedLevel: completedLevel,
    launchedAtMs: session.launchedAtMs,
    shownThisSession: session.shown,
  );
  if (verdict != InterstitialVerdict.show ||
      !service.isReady(AdKind.interstitial)) {
    if (!service.isReady(AdKind.interstitial)) {
      unawaited(service.load(AdKind.interstitial));
    }
    return false;
  }
  final result = await service.show(AdKind.interstitial);
  unawaited(service.load(AdKind.interstitial));
  if (result is AdFailed) return false;
  ref.read(adSessionProvider.notifier).countShown();
  await ref
      .read(playerControllerProvider.notifier)
      .command((p, _, _, now) => PlayerUpdated(p.recordInterstitial(now)));
  return true;
}

/// The local day for Watch & Earn counting.
int adToday(WidgetRef ref) => localDayAt(ref.read(clockProvider)());
