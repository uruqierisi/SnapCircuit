import 'package:snap_circuit/game/ads/ad_config.dart';
import 'package:snap_circuit/game/ads/ad_state.dart';

/// Why an interstitial may or may not show at a natural break.
enum InterstitialVerdict {
  show,
  disabled,
  earlyLevel,
  tooFewCompletions,
  cooldown,
  afterRewarded,
  afterLaunch,
  afterLifeLoss,
  sessionCap,
}

/// The single place that decides interstitials (GDD §16). It is only
/// asked after a completed level, before the next one starts; never
/// during play, boosters, startup or a tutorial.
abstract final class InterstitialPolicy {
  static InterstitialVerdict decide(
    AdConfig config,
    AdState state, {
    required int nowMs,
    required int completedLevel,
    required int launchedAtMs,
    required int shownThisSession,
    bool lostLifeJustNow = false,
  }) {
    final lastShown = state.lastInterstitialMs;
    final lastRewarded = state.lastRewardedMs;
    return switch (null) {
      _ when !config.enabled || !config.interstitialsEnabled =>
        InterstitialVerdict.disabled,
      _ when completedLevel < config.interstitialFirstLevel =>
        InterstitialVerdict.earlyLevel,
      _ when lostLifeJustNow => InterstitialVerdict.afterLifeLoss,
      _ when nowMs - launchedAtMs < config.quietAfterLaunchMs =>
        InterstitialVerdict.afterLaunch,
      _ when state.completions < config.interstitialEveryCompletions =>
        InterstitialVerdict.tooFewCompletions,
      _
          when lastShown != null &&
              nowMs - lastShown < config.interstitialGapMs =>
        InterstitialVerdict.cooldown,
      _
          when lastRewarded != null &&
              nowMs - lastRewarded < config.quietAfterRewardedMs =>
        InterstitialVerdict.afterRewarded,
      _ when shownThisSession >= config.interstitialSessionCap =>
        InterstitialVerdict.sessionCap,
      _ => InterstitialVerdict.show,
    };
  }
}
