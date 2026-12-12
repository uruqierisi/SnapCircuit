# SNAP CIRCUIT — Project Status

_Last updated: 2026-12-12_

## Current phase

| Stage | Status |
|---|---|
| Phase 0: Environment and foundation | **APPROVED** (commit `d7df032`) |
| Pre-development: identity, branding, design system | **APPROVED** (commit `78314f2`, D-031) |
| Phase 1: GDD and implementation planning | **COMPLETED** (approved, `06bee1b`) |
| Phase 2: Pure Dart circuit engine | **COMPLETED / VERIFIED** (approved, `06bee1b`; independently reviewed, D-037) |
| Phase 3: Level format, solver, generator, 100-level campaign | **COMPLETED / VERIFIED** (independently reviewed, D-039) |
| Phase 4: Game session state machine, persistence, resume | **COMPLETED / VERIFIED** |
| Phases 5–12 | PENDING (`docs/DEVELOPMENT_ROADMAP.md`) |

Developer: **ElevateUrBox** (https://elevateurbox.com). App id
`com.elevateurbox.snapcircuit` (Android + iOS). Attribution: **Created by elevateurbox.com**.

## Phase 4 (2026-12-12)

- [x] `lib/game/state/`: immutable `GameSession`. It covers:
  - the GDD tap pipeline, with win checked before out-of-moves;
  - typed rejections;
  - undo with refunds and booster barriers;
  - Free Turn arm and disarm, pause and resume;
  - recovery with extra moves, finalising a failure, and leaving (free before the
    first move) (D-042).
- [x] `lib/game/economy/`: `EconomyConfig` holds the GDD defaults. `Wallet` applies
  each transaction exactly once and never goes negative. `LivesState` regenerates
  offline and resists clock tampering.
- [x] `lib/game/progression/`: `ProgressState` and the `PlayerState` aggregate.
  Settlement applies exactly once: a win records stars, unlocks the next level and
  pays the reward; a failure costs one life; an abandon is free (D-043).
- [x] `lib/game/save/`: save document v1 with a strict codec and a migration chain.
  The v1 fixture is committed (`test/fixtures/saves/`).
- [x] Persistence and loading:
  - `FileSaveStore`: atomic temp, `.bak` and rename; quarantine for unreadable files.
  - `SaveRepository`: primary, then backup, then a recorded reset.
  - `CampaignLoader`: loads off the UI isolate.
  - `PlayerController`: serialised commands, saved before they are shown, resume on
    restart.
- [x] `main.dart` wires the save store in the app-support directory.
  `path_provider` is now a direct dependency (it was already transitive at the
  same version, D-041).
- [x] On the Android emulator (`emulator-5554`, API 37):
  - The app smoke test passes with the new wiring.
  - `integration_test/save_persistence_test.dart` passes: save round-trip, backup
    recovery and quarantine.
  - Campaign load plus validation measured 715 ms (debug build, background isolate).

## Phase 3 (2026-12-12)

- [x] `lib/game/solver/`: general exact branch-and-bound solver over any board state,
  including player-modified ones. Statuses are optimal, feasible, unsolvable or
  unknown. A node limit never yields "unsolvable". Background isolate. Every
  solution is analyzer-verified.
- [x] `lib/game/levels/`: schema v1 with strict codec (JSON-path errors, canonical
  tokens), witness validator, campaign loader, budget and star policy, difficulty
  metrics (D-038, D-040).
- [x] `lib/game/generation/`: mulberry32 PRNG pinned by reference vectors, seeded
  generator (terminals, branching routes, decoys, empties, locks, scramble,
  re-solve), symmetry-aware duplicate signature.
- [x] `assets/levels/campaign_v1.json`: exactly 100 levels.
  - 10 handcrafted (5 tutorials) and 90 generated, 9 of them curated milestones.
  - Board sizes follow the GDD bands: 3×3, then 4×4, 5×5, 5–6, 6×6 and 7×7.
  - Mechanics are introduced with tutorial keys: tees at 8, locks at 16, crosses at
    36 (powered), channels at 41.
  - All 100 costs are proven minimal.
- [x] Tools:
  - `dart run tool/generate_campaign.dart [--check]`: reproducible byte for byte.
  - `dart run tool/validate_campaign.dart --report docs/CAMPAIGN_VALIDATION_REPORT.md`:
    PASS.
- [x] Measured (AOT, desktop):
  - Generation: ≈ 72 s for 100 levels.
  - Full load and validation: ≈ 10 ms.
  - Start solves: p50 0.2 ms, max ≈ 73 ms.
  - Player-state solves on 7×7: max ≈ 83 ms.
- [x] Independent review (D-039): approve, no critical or high findings. Its 4×4 and
  4×5 brute-force cross-check found 0 mismatches. 3 medium and 14 low items
  resolved or recorded.

## Phases 1–2 (2026-12-12)

- [x] GDD v1.0 recorded as the single rules source (`GAME_DESIGN_DOCUMENT.md`, D-032).
- [x] `TECHNICAL_DESIGN_DOCUMENT.md`, `DEVELOPMENT_ROADMAP.md`, `TEST_STRATEGY.md`. Decisions D-032 to D-036.
- [x] `lib/game/circuit/`: directions and port masks, tiles (straight, corner, tee, cross, empty, locked), board + rotation outcomes, terminals and channels, puzzle validation, connectivity/power analysis, receiver states, win condition, flow depth.
- [x] 90 new tests (unit, seeded property, edge cases, architecture allowlist guard). Circuit line coverage 100 %. Mutation check: 3/3 planted defects caught.
- [x] Independent fresh-context review: approve, no critical/high findings. 3 medium and 4 low fixes applied (D-037).
- [x] Measured analysis cost: ≈ 11.5 µs per 7×7 board (desktop AOT).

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

## Latest validation (2026-12-12, Phase 4 tree)

| Check | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed .` | ✅ 0 changed |
| `flutter analyze` | ✅ No issues found |
| `flutter test --coverage` | ✅ 308 passed, 1 skipped (U-4, outstanding requirement). Lines: 99.1 % overall. circuit, levels and economy 100 %; state, progression and solver ≈ 99 %; save 98.7 %; gameplay controller 92.1 % |
| Integration tests (emulator-5554) | ✅ `app_smoke_test`, `save_persistence_test` |
| Campaign validation | ✅ `tool/validate_campaign.dart` PASS (100/100), `generate --check` reproducible |
| Architecture guard | ✅ allowlist: `circuit`, `solver`, `levels`, `generation`, `boosters`, `state`, `economy`, `progression`, `save` use only pure Dart imports |
| Android build / emulator | ✅ debug build installed and both integration tests run on emulator-5554 (Phase 4) |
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

## Pending decisions

Gameplay and economy decisions are settled by GDD v1.0 (provisional balancing
defaults). Persistence is decided (D-041). Still open: in-app logo rendering
(D-029, Phase 6) and the remote repository (D-017). Production
ad configuration, store accounts and trademark clearance remain owner release gates.

## Next step

Phase 5: the Flame board and core gameplay. Tiles rendered from `CircuitAnalysis`,
tap-to-rotate through `GameSession` and `PlayerController`, and per-tile rotation
animation. The tile art and U-4 contrast fix follows, after which the skipped test
is un-skipped. Standing commit authorisation applies (D-036 as amended by the owner
on 2026-12-12).
