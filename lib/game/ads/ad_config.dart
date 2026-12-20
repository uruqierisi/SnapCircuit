import 'package:snap_circuit/game/ads/power_charge.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';

/// Advertising rules (Phase 11, D-064; GDD §16), all in one place.
/// Provisional defaults. Ads only ever run when a live [AdService] is
/// configured; with none (every release build today) nothing here shows.
final class AdConfig {
  const AdConfig({
    this.enabled = true,
    this.watchEarnRewards = const [
      DailyCoins(30),
      DailyCoins(30),
      DailyBooster(BoosterType.hint),
    ],
    this.rewardedExtraMoves = true,
    this.rewardedExtraLife = true,
    this.interstitialsEnabled = true,
    this.interstitialFirstLevel = 11,
    this.interstitialEveryCompletions = 3,
    this.interstitialGapMs = 180000,
    this.interstitialSessionCap = 4,
    this.quietAfterRewardedMs = 120000,
    this.quietAfterLaunchMs = 120000,
    this.powerCharge = PowerChargeConfig.standard,
  });

  /// POWER CHARGE, the voluntary daily rewarded event (Phase 18E). When
  /// enabled it replaces Watch & Earn and shares its daily counter.
  final PowerChargeConfig powerCharge;

  /// Master switch: false disables every ad placement.
  final bool enabled;

  /// Watch & Earn: one reward per voluntary ad, at most three a day.
  final List<DailyReward> watchEarnRewards;

  /// Recovery placements approved by GDD §16.
  final bool rewardedExtraMoves;
  final bool rewardedExtraLife;

  final bool interstitialsEnabled;

  /// No interstitial before this campaign level (none in levels 1–10).
  final int interstitialFirstLevel;

  /// At most one per this many completed levels.
  final int interstitialEveryCompletions;

  /// At least this long between two interstitials.
  final int interstitialGapMs;

  /// At most this many per app session.
  final int interstitialSessionCap;

  /// No interstitial this soon after a rewarded ad.
  final int quietAfterRewardedMs;

  /// No interstitial this soon after launch.
  final int quietAfterLaunchMs;

  /// Never more than three voluntary rewarded ads a day.
  int get watchEarnDailyMax =>
      watchEarnRewards.length < 3 ? watchEarnRewards.length : 3;

  static const AdConfig standard = AdConfig();

  /// Every placement off.
  static const AdConfig disabled = AdConfig(enabled: false);
}
