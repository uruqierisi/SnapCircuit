# Phase 11: Advertising architecture and Watch & Earn

_2026-12-13, branch `feature/post-5.5-commercial-development`. Decision
D-064. Verified on the Android emulator (Pixel 10, API 37); the OPPO A72 was
disconnected by the owner._

## 1. Status: architecture complete, no live advertising

**No real advertising SDK is integrated, and no ad is shown in any release
build.** This is deliberate, for three reasons:

- **Permissions.** The Google Mobile Ads SDK adds the `AD_ID` permission and
  network access. AGENTS.md §8 forbids new Android permissions and ads
  without explicit owner approval.
- **Owner configuration.** Production ad unit ids, an AdMob account, consent
  (UMP) configuration and store disclosures are owner actions (§5).
- **No fake in release.** The master prompt forbids activating a fake
  provider in a release build.

What exists is the full, tested game-side architecture:

- every rule (eligibility, pacing, exactly-once rewards, persistence);
- every placement in the UI;
- a provider interface;
- a **development-only fake** that drives every path on a device without an
  ad account.

A real SDK adapter only has to implement `AdService` (about 150 lines) once
the owner approves it.

## 2. What was built

| Requirement (§13) | Implementation |
|---|---|
| 13.1 Testable abstraction | `AdService` (`lib/services/ads/ad_service.dart`): `initialize`, `isReady`, `load`, `show` → `AdCompleted(token)` / `AdCancelled` / `AdInterrupted` / `AdFailed(offline / noFill / disabled)`, `dispose` |
| Offline-safe | Every call may fail; placements are hidden without a provider or a loaded ad; gameplay never waits on ads |
| 13.2 Watch & Earn | `SigWatchEarnEntry` (ENERGY on Home) and `SigWatchEarnSheet`: three voluntary rewards a day (30 coins · 30 coins · Hint, `AdConfig.watchEarnRewards`, hard cap 3), reward shown before watching, "Ads are never needed to play" |
| Reward only on completion | Rules accept only a completion token; cancelled, interrupted and failed views pay nothing (tested) |
| Exactly once | Each token pays once (`PlayerRejection.adRewardUsed`); the token, reward and counters are saved as one document (save v6) |
| Recovery placements (GDD §16) | Out of Moves: "AD · +5" (same moves as the 75-coin purchase, free). Out of Lives: "WATCH AD · +1 LIFE". Both are only offered while an ad is loaded |
| 13.3 Interstitials | `InterstitialPolicy`, one place: none before level 11, at most 1 per 3 completed campaign levels, ≥ 180 s apart, none within 120 s of launch or of a rewarded ad, none after a life loss, session cap 4, master switches. Shown only at the NEXT break after a win, never during play, boosters, startup or a daily challenge |
| Configuration | `AdConfig` (`enabled`, per-placement switches, every number); `AdConfig.disabled` turns everything off |
| 13.5 Development mode | `DevAdService` and `SigDevAdSheet`, a sheet titled "DEVELOPMENT TEST AD · Not a real advertisement". Debug builds only, and only with `--dart-define=SNAP_DEV_ADS=true`. `adServiceFor(release: true, …)` always returns `NoAdService` (tested) |
| Backgrounding | Leaving the app while the dev sheet is open counts as interrupted, with no reward; a real adapter maps the SDK's dismissal without a reward callback the same way |

## 3. Verification

| Check | Result |
|---|---|
| `dart format`, `flutter analyze` | Clean / no issues |
| `flutter test` | **840 passed** (+26 this phase) |
| Rules (`test/game/ads/`) | Daily cap and order; reset next day; duplicate token refused; disabled config; token pruning; extra moves only when out of moves; extra life only below full; placement switches; every interstitial rule; JSON |
| Save | v5 → v6 migration, v6 fixture round-trip, invalid `ads` reported at `save.ads` |
| Widget tests (`test/features/ads/`) | Release guard; dev fake: loading, no fill, offline, cancel, interrupt, dispose; Home has no ENERGY without a provider; Watch & Earn: completed → paid and saved, cancelled or interrupted → nothing, duplicate callback → "REWARD ALREADY COLLECTED", offline → "NO AD AVAILABLE RIGHT NOW"; Out of Moves ad → +5 moves, no coins; interstitial only on NEXT after a win, pacing saved; surfaces fit 320 × 640 in both themes |
| Emulator integration (`integration_test/phase11_ads_test.dart`, isolated test id, dev fake) | **Passed.** Watch & Earn in both themes: dev sheet, then FINISH VIEW pays 30 coins, then CLOSE EARLY pays nothing. Out of Lives: a finished view restores a life. 12 captures in `build/evidence/phase11/screens/` |
| Physical OPPO A72 | Queued |

## 4. Privacy defaults

- No identifiers are collected and no network call exists.
- When a real SDK is added, it must request **non-personalised ads** by
  default (13+ audience, GDD §16) unless valid consent and age rules allow
  otherwise.
- No compliance is claimed. Nothing is configured with any ad network.

## 5. Owner actions before production ads

1. Approve adding the Google Mobile Ads SDK (and its `AD_ID` and
   `INTERNET` permissions), or another provider.
2. Create the AdMob account and app. Provide the app id and the rewarded and
   interstitial unit ids, through build configuration, never in Git.
3. Configure consent (Google UMP / an IAB TCF CMP) for the EEA, UK and
   Switzerland, and decide age settings (tag-for-under-age, max ad content
   rating) for a 13+ audience.
4. iOS: decide on App Tracking Transparency (the default is to not request
   it and serve non-personalised ads), the SKAdNetwork ids and the privacy
   manifest.
5. Complete the Play Data safety and App Store privacy disclosures, and the
   advertising ID declaration.
6. Review the Watch & Earn values and interstitial pacing in `AdConfig`
   (provisional) against the economy. Coins already accumulate.

## 6. Owner updates (2026-12-13): deferred

Live advertising integration is **deferred** (D-068):

- AdMob does not accept publishers in Kosovo.
- The owner then suspended all ad-network work pending a provider choice
  and publisher eligibility.

The architecture in this report is kept intact and provider-neutral.
Release builds use `NoAdService`, and every ad action stays hidden.

The owner's variable interstitial policy is recorded in D-068 for
implementation when ads resume:

- 3–10 levels;
- a 30 % chance after a failure;
- a 90 s cooldown;
- 15 a day;
- levels 1–5 ad-free.

The mandatory internet requirement (D-067) is implemented independently
of any ad provider.
