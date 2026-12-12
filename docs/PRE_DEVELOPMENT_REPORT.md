# SNAP CIRCUIT — Pre-Development Report

_Date: 2026-12-12 · Base commit: `d7df032` (main) · **Approved by the owner (D-031)** and committed locally._

Legend: **COMPLETED** · **VERIFIED** (measured/tested) · **PENDING** ·
**BLOCKED** · **REQUIRES APPROVAL**

## 1. Decisions received and applied

| Owner decision | Applied as | Status |
|---|---|---|
| Official identity (name, developer, website, ids, audience, genre) | D-018; `AppConstants`; docs | COMPLETED, VERIFIED (tests) |
| Brand package approved and must not be altered | D-019; originals untouched | VERIFIED (19/19 hashes unchanged) |
| Validate all brand assets; derive only if unsuitable | ASSET_INVENTORY §1–4; D-020 | COMPLETED, VERIFIED |
| Mandatory "Created by elevateurbox.com" | D-025; `AppConstants.attribution`; BRAND_GUIDELINES §2 | COMPLETED in docs and constants; in-app placements PENDING (screens not built yet) |
| Approved design direction, typography, colour | D-021, D-022; DESIGN_SYSTEM | COMPLETED, VERIFIED |
| Light / Dark / System, persisted | Already implemented (`ThemeModeController`); tokens per theme | VERIFIED (tests + device) |
| Board ~90 % width, square tiles, 8–12 % radius | `LayoutTokens`, `Radii` | COMPLETED (tokens); board rendering PENDING |
| Five boosters; no permanent economy | D-026 | COMPLETED (documented); implementation PENDING (GDD) |
| Original device art | ASSET_INVENTORY §7, DESIGN_SYSTEM §8 | PENDING (art) |
| Game feel and reduced motion | `Motion` tokens + `Motion.resolve` | COMPLETED (tokens) |
| Audio direction (V5 audio is reference only) | D-027; ASSET_INVENTORY §8 | COMPLETED (documented) |
| Retention and monetization boundary | D-028 | COMPLETED (documented) |
| Unity visual-only; large media out of Git | D-016, D-015 retained | VERIFIED |
| Preserve infrastructure, ids, CI, tests | No infrastructure replaced | VERIFIED |
| No commit until approval; no AI trailers | Working tree left uncommitted | VERIFIED |

## 2. Files inspected

- Repository: all docs, `lib/`, `test/`, platform configs, `.gitignore`, git log and status.
- `design-references/branding/`: README.txt, 9 SVG (full source read), 9 PNG, Brand-Preview.png.
- `design-references/screenshots/`: 17 PNG, re-sampled for surface colours. README.txt.
- `design-references/SNAP_CIRCUIT_V5.mp4`: hash check only (content reviewed earlier).
- Upstream font repositories: file listings, licences, TTF `name`/`OS/2` tables.

## 3. Branding validation summary (details: ASSET_INVENTORY)

| Check | Result |
|---|---|
| File integrity | VERIFIED: all PNGs pass structure/CRC checks; all SVGs are well-formed XML |
| Dimensions / aspect | VERIFIED: SVG canvas = viewBox; PNGs 2048-wide exports at the exact SVG aspect (04: 0.07 % rounding) |
| True vector? | VERIFIED: every SVG is pure paths/circles/mask; no embedded raster, no live text, no external refs |
| Transparency | VERIFIED: matches the brand README |
| Sharpness | VERIFIED: PNG vs Chrome render of its own SVG, mean Δ ≤ 0.29/255 |
| Colour | VERIFIED: only `#0066FF`, `#080F1E`, `#FFFFFF`, `#000000` (plus anti-aliasing) |
| Small sizes | VERIFIED: symbol readable to 24 px (16 px shape only); wordmark lockups need ≥ 120–160 px width |
| iOS icon | VERIFIED (files): 03 is 1024 RGB, no alpha, square; set generated. Runtime PENDING (Mac) |
| Android icon | 03 **unsuitable** for adaptive masks (45.5 dp vs 33 dp safe zone). Derivative VERIFIED on the emulator |
| Dark-UI logos | 01/02/04 **unsuitable** on dark (navy ink); 05/06 opaque. Transparent on-dark derivatives created |
| Splash 09 | Approved composition. Rebuild as a Flutter vector layout (not a stretched 9:16 bitmap) |

## 4. Design reference findings

V5 (17 screenshots + 125 s video) defines layout, HUD, tools bar, panels and
flows (DESIGN_REFERENCES §3). Surface colours missing from the V5 notes were
**sampled** from the screenshots and documented as such. The V5 "S" mark is
superseded by the official brand. V5's unlimited Undo/Shuffle is **not** a
production rule.

## 5. Technical limitations

- **iOS:** cannot be compiled, signed or run on Windows. All iOS changes are file-level only. BLOCKED on Mac access.
- **CI:** cannot run without a remote (intentional).
- **SVG in Flutter:** the logo's `<mask>` needs a renderer that supports masks (D-029).
- **Android 12+ splash:** only an icon on a colour. The branded splash with attribution must be a Flutter screen.
- **Icon generation:** depends on Chrome as the SVG rasteriser (documented in SETUP §6a).

## 6. Missing assets

Summary (full list in ASSET_INVENTORY §7–8): tile and board art, power sources,
**receiver devices × 5 states × 2 themes (original)**, booster/HUD icons, level-map
art, menu hero illustration, effects/particles, all SFX and music, store and
marketing graphics. No placeholder files exist in the repo yet.

## 7. Game Design Document decisions still required

1. Level list, board sizes per level, difficulty curve, tutorial levels.
2. Tile set per stage (straight/corner/T/cross/locked/others), multi-source rules, whether circuits must avoid mixing colours, short-circuit/leak rules.
3. Win condition details (all receivers powered? unused tiles allowed?) and the move-limit formula.
4. Hand-authored vs generated levels; generator constraints; solvability guarantee method.
5. Booster behaviours (Hammer target rules, Hint depth, Undo scope, Shuffle eligibility, Free Turn rules) and their economy.
6. Lives (max, regeneration, retry cost), coins (sources/sinks), stars (thresholds), rewards per level.
7. Device collection roster and unlock schedule; level map worlds/sectors.
8. Daily rewards/challenges; ad placements and frequency caps; IAP catalogue (if any); consent flows.
9. Progress persistence format and migration (D-005).
10. Audio list confirmation and sourcing (in-house, commissioned or licensed).

## 8. Development readiness

| Area | Readiness |
|---|---|
| Toolchain, CI config, tests, Android build | READY |
| Identity, ids, attribution constants | READY |
| Brand assets, icons, launch screens | READY (Android verified; iOS PENDING) |
| Design tokens, fonts, themes | READY |
| Architecture boundaries | READY (documented) |
| Gameplay rules, economy, content | **BLOCKED on the GDD** |
| Production art and audio | PENDING (original asset creation) |

## 9. Recommended implementation order (after GDD approval)

1. **Circuit core (pure Dart, TDD):** tile model, rotation, connectivity graph, power propagation, win detection, immutable `BoardState`.
2. **Levels:** JSON schema, validator, solver; a test that proves every shipped level is solvable within its move limit.
3. **Game session state:** moves, outcomes, undo history; booster behaviours as pure functions; economy config loader (values from the GDD).
4. **Board rendering (Flame):** tiles drawn from tokens, rotation and snap animation, power flow, input; replaces `dev_smoke`.
5. **Core screens:** Flutter splash with attribution → main menu (footer attribution) → gameplay HUD and tools bar → victory/defeat panels → settings (theme, audio, haptics, About with link, credits).
6. **Services:** audio (flame_audio, lifecycle-aware), haptics, progress persistence.
7. **Progression:** level map, stars, device collection.
8. **Game-feel pass:** particles, rewards, reduced-motion variants; performance profiling at 60 fps.
9. **Generation** (if the GDD calls for it): seeded generator + solver verification.
10. **Later, on approval:** retention features, then ads/IAP behind the existing interfaces; store assets; iOS verification on a Mac.

## 10. Confirmation

**No gameplay has been implemented.** There is no puzzle engine, level
progression, economy, booster system, advertising or production gameplay screen.
The only runtime UI is still the Phase 0 smoke-test screen, now using the
approved tokens and fonts.
