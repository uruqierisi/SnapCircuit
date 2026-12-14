# Phase 15 Report: Release Readiness (nothing published)

_2026-12-14. No upload, submission, store account change, purchase or
signing-key generation was made. Platform requirements were checked
against Google's pages on this date (links in §5)._

## 1. Android

| Item | State | Evidence |
|---|---|---|
| Application id | `com.elevateurbox.snapcircuit` (D-014) | `aapt2 dump badging` |
| Display name | SNAP CIRCUIT | same |
| Version | 0.1.0 (1), from `pubspec.yaml` | same |
| SDK levels | min 24, target 36, compile 36 | same |
| Target API rule | Play requires API 36 for new apps and updates from 31 Aug 2026 (extension to 1 Nov 2026 on request). **Met.** | §5 |
| Permissions (release) | `INTERNET` only (D-067); the second entry is AndroidX's internal non-exported receiver permission | same |
| ABIs | arm64-v8a, armeabi-v7a, x86_64 | same |
| Release APK | 57,140,989 B (all three ABIs) | `build/evidence/phase16/apk_size.txt` |
| Release AAB | 55,900,024 B. Download for an arm64 phone estimated at about 21 MB (native 18.1 MB plus about 3 MB of assets). An estimate, not measured with bundletool. | `build/evidence/phase15/build_aab.log` |
| Signing | **Not uploadable yet.** Release builds read the owner's upload key from `android/key.properties` (gitignored). No key exists on this machine, so both artifacts are signed with the Android debug certificate (`CN=Android Debug`). | `android/app/build.gradle.kts` |
| Orientation | Portrait (manifest, `SystemChrome`); Android 16+ ignores locks on screens ≥ 600 dp, and layouts tolerate it | AGENTS.md §10 |

**To produce an uploadable AAB (owner):**
1. Create an upload keystore. Keep it outside the repository and back it
   up. Enrol in Play App Signing.
2. Write `android/key.properties` with `storeFile` (path relative to
   `android/`), `storePassword`, `keyAlias` and `keyPassword`.
3. Run `flutter build appbundle --release` and check with `apksigner
   verify --print-certs` that the signer is no longer Android Debug.

## 2. iOS (not built: Windows host)

No iOS build was attempted or claimed. Verified in configuration only:
- Bundle id `com.elevateurbox.snapcircuit`, display name SNAP CIRCUIT.
- Portrait orientation on iPhone (iPad: portrait and upside down),
  `UIRequiresFullScreen`.
- Deployment target 15.0. Icons are generated from the approved Concept A
  artwork (D-060).

Remaining, which needs macOS and Xcode:
- Signing team, certificates and provisioning profiles.
- A first archive build.
- An app-level **privacy manifest** (`PrivacyInfo.xcprivacy`). None
  exists yet. The plugins ship their own; the app's required-reason API
  use, for example file timestamps, must be reviewed in Xcode.
- App Store Connect record, then TestFlight.

## 3. Store listing

Drafts in `docs/STORE_LISTING_DRAFT.md`: title, subtitle, short and full
description, promotional text, category, screenshot plan and feature
graphic concept. They mention only implemented features: 10,000 levels,
five boosters, dailies and events, devices, themes, and the internet
requirement. Ads and real-money purchases are not live and are not
mentioned. The attribution is "Created by elevateurbox.com".

## 4. Compliance review (outstanding items, not claims)

| Area | Current state | Needed before submission |
|---|---|---|
| Data safety (Play) / App Privacy (Apple) | The app sends no personal data. Release builds record no analytics (D-069). The only network use is an anonymous reachability request to `www.gstatic.com` / `cp.cloudflare.com` `generate_204` (D-067); those providers receive the device IP, as with any request. | Owner fills the forms. Expected answer: no data collected or shared. Confirm how the reachability request is disclosed. |
| Privacy policy | None published | A public URL, required by both stores even with no data collected. Owner and legal. |
| Advertising | Deferred (D-068). No SDK, no ad ID, no consent flow. | Declare "no ads" while this holds. Adding ads later needs an SDK, consent (UMP), a policy update and new answers. |
| In-app purchases | Infrastructure only (D-066). No billing library, no products, no billing permission. | Store products, the billing plugin and server-side verification, all owner actions. Declare "no in-app purchases" until then. |
| Age rating | Target 13+. No violence or user interaction. Energy Crates give only free in-game items. | Owner completes IARC (Play) and the Apple questionnaire. |
| Internet requirement | An internet connection is required to play (D-067). | State it in the listing (done in the draft). |
| SDKs | Flutter, Flame, flame_audio, Riverpod, path_provider, shared_preferences; no third-party data SDKs | Re-check SDK index notices at submission. |
| App signing | Debug-signed (§1) | Owner upload key |
| Trademark | "SNAP CIRCUIT" not cleared by us | Owner trademark search in target markets |
| Physical devices | Emulator verified (Phases 14 and 16); OPPO A72 verified through Phase 9 | Re-run the hardware queue on the OPPO, and at least one more device class, before launch |

## 5. Sources

- Google Play Console Help, "Target API level requirements":
  https://support.google.com/googleplay/android-developer/answer/11926878
- Android Developers, "Meet Google Play's target API level requirement":
  https://developer.android.com/google/play/requirements/target-sdk

## 6. Release checklist: owner decisions and external approvals

1. Upload key and Play App Signing (§1).
2. Privacy policy URL and support email.
3. Data safety and App Privacy answers.
4. Content rating questionnaires.
5. Business model at launch: ads and IAP stay off, or enable them, each
   with its own owner approval, providers and payouts.
6. Trademark clearance for the name.
7. iOS: Apple developer account, a Mac with Xcode, signing, privacy
   manifest.
8. Final listing copy and screenshots (drafts provided).
9. Hardware verification on the OPPO A72 (queued).
10. Internal testing track or TestFlight before any public release.
