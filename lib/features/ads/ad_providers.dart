import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/game/ads/ad_config.dart';
import 'package:snap_circuit/services/ads/ad_service.dart';
import 'package:snap_circuit/services/ads/dev_ad_service.dart';

/// Opt-in for the development fake: `--dart-define=SNAP_DEV_ADS=true`.
const bool devAdsRequested = bool.fromEnvironment('SNAP_DEV_ADS');

/// The provider the composition root installs (Phase 11, D-064).
/// A release build always gets [NoAdService]: the development fake can
/// never ship, and no real provider exists until the owner configures one.
AdService adServiceFor({
  required bool release,
  required bool devAds,
  required DevAdPresenter present,
}) => release || !devAds ? const NoAdService() : DevAdService(present);

/// Ad rules; [AdConfig.standard] unless overridden.
final adConfigProvider = Provider<AdConfig>((_) => AdConfig.standard);

/// The ad provider; [NoAdService] unless the composition root installs one.
final adServiceProvider = Provider<AdService>((_) => const NoAdService());

/// Root navigator, so the development stand-in sheet can open anywhere.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// This app session's interstitial pacing: launch time and count shown.
final class AdSession extends Notifier<({int launchedAtMs, int shown})> {
  @override
  ({int launchedAtMs, int shown}) build() =>
      (launchedAtMs: ref.read(clockProvider)(), shown: 0);

  void countShown() =>
      state = (launchedAtMs: state.launchedAtMs, shown: state.shown + 1);
}

final adSessionProvider =
    NotifierProvider<AdSession, ({int launchedAtMs, int shown})>(AdSession.new);
