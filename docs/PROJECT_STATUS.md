# SNAP CIRCUIT — Project Status

_Last updated: 2026-12-12_

## Current phase

| Stage | Status |
|---|---|
| Phase 0: Environment and foundation | **APPROVED** (commit `d7df032`) |
| Pre-development: identity, branding, design system, assets, docs | **APPROVED** (D-031). Committed locally: `chore: apply official branding and design system foundation` |
| Gameplay development | **NOT STARTED.** Waiting for the Master Development Prompt and the Game Design Document |

Developer: **ElevateUrBox** (https://elevateurbox.com). App id
`com.elevateurbox.snapcircuit` (Android + iOS). Attribution: **Created by elevateurbox.com**.

## Pre-development work (2026-12-12)

- [x] Official identity recorded (D-018). Brand package approved and kept immutable (D-019).
- [x] Branding package validated: 9 SVG (pure vector), 9 PNG (faithful exports), transparency, colours, readability, platform suitability. See `docs/ASSET_INVENTORY.md`.
- [x] 5 faithful derivatives created for the cases where the originals are unsuitable (D-020).
- [x] App icons: iOS from approved 03; Android adaptive + monochrome + legacy; Web. Reproducible script (D-024).
- [x] Native launch screens set to Midnight Navy; Android 12+ system splash verified on the emulator.
- [x] Fonts bundled (Space Grotesk 400/700, Barlow Condensed 700, OFL verified, licences registered) (D-021).
- [x] Design tokens implemented: palette, semantic light/dark colours, typography, spacing, radii, layout, motion (D-022).
- [x] WCAG AA contrast enforced by tests (D-023).
- [x] Docs: BRAND_GUIDELINES, DESIGN_SYSTEM, ASSET_INVENTORY, PRE_DEVELOPMENT_REPORT (new); DECISIONS, AGENTS, README, ARCHITECTURE, SETUP, DESIGN_REFERENCES (updated).

## Latest validation (2026-12-12, final tree)

| Check | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed .` | ✅ 0 changed |
| `flutter analyze` | ✅ No issues found |
| `flutter test --coverage` | ✅ 44 passed, 1 skipped (documented: light-tile contrast pending tile art), line coverage 97.6 % |
| `flutter test integration_test -d emulator-5554` | ✅ 1/1 |
| `flutter build apk --debug` | ✅ package `com.elevateurbox.snapcircuit`, label `SNAP CIRCUIT`, icon `mipmap-anydpi-v26/ic_launcher.xml` |
| Emulator (Android 17) | ✅ navy system splash with full symbol; adaptive icon in a circle mask, terminals intact; app renders with bundled fonts and tokens; no Flutter exceptions |
| Reference originals | ✅ 19/19 branding files byte-identical (SHA-256); V5 screenshots unchanged (git); video hash unchanged |
| Application identifiers | ✅ unchanged |
| iOS build/runtime | ⏳ PENDING: requires macOS |

## Unresolved issues / caveats

| # | Issue | Action |
|---|---|---|
| U-1 | iOS runtime validation **PENDING**: not built or run (icons and launch screen edited, untested on device) | Mac verification (`docs/SETUP.md` §7) |
| U-2 | CI never executed (no remote, by decision) | When a remote is approved |
| U-3 | Android 16+ ignores the portrait lock on ≥ 600 dp | Adaptive layout (`LayoutTokens.maxContentWidth`) |
| U-4 | Light-theme coloured tiles + white conduits fail 3:1 for gold/green. **Outstanding requirement:** the contrast test stays skipped, not removed or weakened | Solve in tile art (DESIGN_SYSTEM §5), then un-skip the test |
| U-5 | Intermittent cold-start black frame (seen once, right after install, debug build; not reproduced) | **Release validation task:** profile/release build cold starts on the emulator and a physical device |
| U-6 | In-app SVG rendering of the masked logo undecided | D-029 when the first logo screen is built |
| U-7 | Trademark clearance search **PENDING** | Owner action before registration |

## Pending decisions (owner / GDD)

1. All economy and progression values: lives, regeneration, coins, prices, rewards, move limits, stars, booster limits including Undo/Shuffle, ad rewards (D-026).
2. Exact booster behaviours (Hammer especially), level progression, difficulty curve, generation algorithm.
3. Structured progress persistence: SharedPreferences JSON vs Hive CE (D-005).
4. Device roster for receivers, and whether art/audio are produced in-house or commissioned.
5. Monetization specifics: ad placements, consent flow, IAP (D-028).
6. Remote repository (D-017).

## Next step

Wait for the Master Development Prompt and the complete Game Design Document.
Gameplay implementation does not start before then.
