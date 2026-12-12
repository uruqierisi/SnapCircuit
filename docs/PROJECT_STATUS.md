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
| Phases 4–12 | PENDING (`docs/DEVELOPMENT_ROADMAP.md`) |

Developer: **ElevateUrBox** (https://elevateurbox.com). App id
`com.elevateurbox.snapcircuit` (Android + iOS). Attribution: **Created by elevateurbox.com**.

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

## Latest validation (2026-12-12, Phase 3 tree)

| Check | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed .` | ✅ 0 changed |
| `flutter analyze` | ✅ No issues found |
| `flutter test --coverage` | ✅ 221 passed, 1 skipped (U-4, outstanding requirement). Lines: 99.2 % overall. circuit 100 %, levels 100 %, solver 99.3 %, generation 98.2 % |
| Campaign validation | ✅ `tool/validate_campaign.dart` PASS (100/100), `generate --check` reproducible |
| Architecture guard | ✅ allowlist: `circuit`, `solver`, `levels`, `generation`, `boosters` use only pure Dart imports |
| Android build / emulator | Unchanged since `78314f2` (no platform or UI changes in Phases 1–3); re-verified in Phase 5 |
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
defaults). Still open: the persistence implementation (D-005, decided in Phase 4),
in-app logo rendering (D-029, Phase 6), and the remote repository (D-017). Production
ad configuration, store accounts and trademark clearance remain owner release gates.

## Next step

Phase 4: game session state machine, player progress, wallet and lives, the
versioned atomic save, and resume. Standing commit authorisation applies (D-036 as
amended by the owner on 2026-12-12).
