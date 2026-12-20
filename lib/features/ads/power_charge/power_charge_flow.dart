import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/shell/sig_navigation.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/ads/ad_providers.dart';
import 'package:snap_circuit/features/ads/power_charge/power_charge_phase.dart';
import 'package:snap_circuit/features/ads/power_charge/sig_power_charge_screen.dart';
import 'package:snap_circuit/features/analytics/analytics_providers.dart';
import 'package:snap_circuit/features/connectivity/connectivity_controller.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/game/progression/player_power_charge.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/services/ads/ad_service.dart';
import 'package:snap_circuit/services/ads/dev_ad_service.dart';
import 'package:snap_circuit/shared/signature/sig_cinematic_transition.dart';

/// Campaign levels won in this app session (POWER CHARGE may open by
/// itself only after [PowerChargeConfig.autoAfterRounds] of them).
final class PowerChargeRounds extends Notifier<int> {
  @override
  int build() => 0;

  void won() => state = state + 1;
}

final powerChargeRoundsProvider = NotifierProvider<PowerChargeRounds, int>(
  PowerChargeRounds.new,
);

/// Whether POWER CHARGE is offered: the event is on and a provider that
/// can really show videos is installed. A release build has none until
/// the owner configures one, so the event stays hidden there.
bool powerChargeOffered(WidgetRef ref) {
  final player = ref.read(playerControllerProvider).value?.player;
  return player != null &&
      player.powerChargeOn(ref.read(adConfigProvider)) &&
      ref.read(adServiceProvider).isLive;
}

/// Time until the local day (and the chambers) reset.
Duration powerChargeUntilReset(WidgetRef ref) {
  final now = ref.read(clockProvider)();
  final reset = startOfLocalDay(localDayAt(now) + 1);
  return Duration(milliseconds: reset - now);
}

/// How long to wait for a video to load before calling it unavailable.
const Duration powerChargeLoadWait = Duration(seconds: 8);

/// Requests one video and pays its chamber **only** for a completed view
/// ([AdCompleted] with a token not paid before). Closing early,
/// interruptions and failures pay nothing.
Future<PowerChargeWatch> watchPowerCharge(
  WidgetRef ref,
  void Function(PowerChargePhase) report,
) async {
  final service = ref.read(adServiceProvider);
  if (ref.read(connectivityControllerProvider).isOffline) {
    return PowerChargeWatch.offline;
  }
  if (!service.isReady(AdKind.rewarded)) {
    try {
      await service.load(AdKind.rewarded).timeout(powerChargeLoadWait);
    } on TimeoutException {
      return PowerChargeWatch.unavailable;
    }
    if (!service.isReady(AdKind.rewarded)) {
      return PowerChargeWatch.unavailable;
    }
  }
  report(PowerChargePhase.showing);
  track(ref, 'ad_offer_accepted', const {'kind': 'power_charge'});
  final result = await service.show(AdKind.rewarded);
  unawaited(service.load(AdKind.rewarded));
  track(ref, 'ad_result', {
    'kind': 'power_charge',
    'completed': result is AdCompleted,
  });
  switch (result) {
    case AdCompleted(:final token):
      report(PowerChargePhase.rewardPending);
      final paid = await ref
          .read(playerControllerProvider.notifier)
          .command(
            (p, _, economy, now) => p.claimPowerCharge(
              ref.read(adConfigProvider),
              economy,
              localDayAt(now),
              token,
              nowMs: now,
            ),
          );
      return paid is PlayerUpdated
          ? PowerChargeWatch.rewarded
          : PowerChargeWatch.refused;
    case AdCancelled():
      return PowerChargeWatch.cancelled;
    case AdInterrupted():
      return PowerChargeWatch.interrupted;
    case AdFailed(failure: AdFailure.offline):
      return PowerChargeWatch.offline;
    case AdFailed():
      return PowerChargeWatch.unavailable;
  }
}

/// The open Power Charge route, so a second request never stacks one.
Route<void>? _openRoute;

/// Opens POWER CHARGE (from Home, or by itself at a natural break).
Future<void> openPowerCharge(BuildContext context, WidgetRef ref) async {
  if (_openRoute?.isActive ?? false) return;
  final dark = SigNavigation.paletteOf(context).dark;
  unawaited(ref.read(adServiceProvider).load(AdKind.rewarded));
  final route = PageRouteBuilder<void>(
    transitionDuration: SigCinematicTransition.duration(fromLight: !dark),
    reverseTransitionDuration: SigMotion.panelIn,
    pageBuilder: (route, _, _) => Consumer(
      builder: (context, ref, _) {
        final config = ref.watch(adConfigProvider);
        final player = ref.watch(playerControllerProvider).value?.player;
        final today = localDayAt(ref.read(clockProvider)());
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations:
                MediaQuery.disableAnimationsOf(context) ||
                ref.watch(preferencesControllerProvider).reducedMotion,
          ),
          child: SigPowerChargeScreen(
            config: config.powerCharge,
            charged: player?.powerChargeStatus(config, today).charged ?? 0,
            coins: player?.wallet.balance ?? 0,
            untilReset: () => powerChargeUntilReset(ref),
            onWatch: (report) => watchPowerCharge(ref, report),
            onClose: () => Navigator.of(route).maybePop(),
            feedback: ref.read(feedbackProvider),
            simulated: ref.read(adServiceProvider) is DevAdService,
          ),
        );
      },
    ),
    transitionsBuilder: (_, animation, _, child) =>
        SigCinematicTransition.build(
          animation: animation,
          fromLight: !dark,
          child: child,
        ),
  );
  _openRoute = route;
  await Navigator.of(context).push(route);
}

/// At a natural break after a won campaign level (victory and milestone
/// celebrations finished, before the next level): opens POWER CHARGE by
/// itself when it is due. The presentation is saved **before** it shows,
/// so it opens at most once a local day even if the app closes. Returns
/// whether it opened.
Future<bool> powerChargeAtBreak(BuildContext context, WidgetRef ref) async {
  if (!powerChargeOffered(ref)) return false;
  final player = ref.read(playerControllerProvider).value?.player;
  final today = localDayAt(ref.read(clockProvider)());
  if (player == null ||
      !player.powerChargeDue(
        ref.read(adConfigProvider),
        today,
        roundsWon: ref.read(powerChargeRoundsProvider),
      )) {
    return false;
  }
  final saved = await ref
      .read(playerControllerProvider.notifier)
      .command(
        (p, _, _, now) =>
            PlayerUpdated(p.markPowerChargePresented(localDayAt(now))),
      );
  if (saved is! PlayerUpdated || !context.mounted) return false;
  await openPowerCharge(context, ref);
  return true;
}
