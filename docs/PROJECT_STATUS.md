# SNAP CIRCUIT — Project Status

_Last updated: 2026-12-23 (Phase 18F.1 release candidate on the emulator; physical checks deferred; Phase 19 not started)_

## Current phase

| Stage | Status |
|---|---|
| Phase 0: Environment and foundation | **APPROVED** (commit `d7df032`) |
| Pre-development: identity, branding, design system | **APPROVED** (commit `78314f2`, D-031) |
| Phase 1: GDD and implementation planning | **COMPLETED** (approved, `06bee1b`) |
| Phase 2: Pure Dart circuit engine | **COMPLETED / VERIFIED** (approved, `06bee1b`; independently reviewed, D-037) |
| Phase 3: Level format, solver, generator, 100-level campaign | **COMPLETED / VERIFIED** (independently reviewed, D-039) |
| Phase 4: Game session state machine, persistence, resume | **COMPLETED / VERIFIED** |
| Phase 5: Flame board and core gameplay | **Functionally accepted**; visuals superseded by Phase 5.1 |
| Phase 5.1: Premium visual overhaul | **Not approved as final art direction** (owner, Phase 5.2 brief) |
| Phase 5.2: Art direction concepts | **3 concepts implemented in an isolated design lab (branch `design/phase-5.2-concepts`) — awaiting owner selection** (`docs/PHASE5_2_ART_DIRECTION_COMPARISON.md`) |
| Phase 5.3: Concept D "SNAP CIRCUIT Signature" | **Implemented in the design lab (branch `design/phase-5.3-signature`) — awaiting owner review, not approved** (`docs/PHASE5_3_SIGNATURE_ART_DIRECTION.md`) |
| Phase 5.4: Premium refinement of Concept D | **APPROVED by the owner as the production direction** (D-055) |
| Phase 5.5: Production design integration | **Implemented on `feature/phase-5.5-production-design`, not merged — awaiting owner review** (`docs/PHASE5_5_PRODUCTION_INTEGRATION_REPORT.md`) |
| Phase 5.5 review | **APPROVED by the owner** (OPPO A72); Phases 6–15 authorised for autonomous delivery (D-056) |
| Phase 6: Boosters and audio performance | **COMPLETED** on `feature/post-5.5-commercial-development` (hardware timing pending) (`docs/PHASE6_BOOSTERS_AND_PERFORMANCE_REPORT.md`) |
| Phase 7: Home Hub, navigation, Level Map | **COMPLETED** (`docs/PHASE7_COMMERCIAL_GAME_HUB_REPORT.md`) |
| Phase 8: Economy, Energy Store, Profile, Collection | **COMPLETED** (`docs/PHASE8_ECONOMY_AND_COLLECTION_REPORT.md`) |
| Owner update after the Phase 8 review | **COMPLETED** (D-060). The changes are 3-minute lives, a visible Cancel, the studio intro, the power-lab Home and the Concept A icon. Verified on the OPPO A72 (`docs/OWNER_UPDATE_PHASE8_REVIEW_REPORT.md`); booster and perf timing are pending reconnection. |
| Phase 9: Daily rewards, daily challenge, Voltage Streak | **COMPLETED** (D-061, `docs/PHASE9_RETENTION_SYSTEMS_REPORT.md`) |
| Startup redesign (owner review) | **COMPLETED** (D-062, `docs/STARTUP_EXPERIENCE_REPORT.md`); OPPO re-recording after the system-bar fix is queued |
| Phase 10: Power events, Reactor, Energy Crates | **COMPLETED** (D-063, `docs/PHASE10_POWER_EVENTS_REPORT.md`); verified on the emulator |
| Phase 11: Ads architecture, Watch & Earn | **COMPLETED** (D-064, `docs/PHASE11_ADVERTISING_REPORT.md`); no live SDK, owner actions listed |
| Phase 11.5: Milestone celebrations (owner request) | **COMPLETED** (D-065, `docs/PHASE11_5_CELEBRATIONS_REPORT.md`) |
| Internet required to play (owner decision) | **COMPLETED** (D-067); live advertising **DEFERRED** (D-068) |
| Phase 12: IAP infrastructure | **COMPLETED** (D-066, `docs/PHASE12_PURCHASE_INFRASTRUCTURE_REPORT.md`); no live store |
| Phase 13: Analytics | **COMPLETED** (D-069, `docs/PHASE13_ANALYTICS_REPORT.md`); local only |
| Phase 16: 10,000-level campaign (owner expansion) | **COMPLETED** (D-070, `docs/PHASE16_CAMPAIGN_10000_REPORT.md`); 10,000 levels validated, emulator verified |
| Phase 14: Production QA | **COMPLETED** (D-071, `docs/PHASE14_PRODUCTION_QA_REPORT.md`); 956 tests, 12/12 device suites on the emulator; OPPO timing pending |
| Phase 15: Release readiness | **COMPLETED** (`docs/PHASE15_RELEASE_READINESS_REPORT.md`); not published; uploadable build needs the owner's upload key |
| Phase 17: Premium commercial experience (owner brief) | **IMPLEMENTED on the emulator** (D-072, D-073; `docs/PHASE17_PREMIUM_COMMERCIAL_EXPERIENCE_REPORT.md`, `docs/PHASE17_CONTINUATION_REPORT.md`): all checkpoints 17.0–17.11 delivered, P9 applied, Looks shop (48 items, save v10), Profile and achievements, game feel and reward motion. Open: OPPO hardware checks (phone not connected), P2 (owner decision), funded illustration (owner decision) |
| Phase 18: Final premium quality overhaul (owner master prompt) | **CANDIDATE READY FOR OWNER REVIEW** on `feature/phase-18-premium-quality` (D-074–D-076; `docs/PHASE18_PREMIUM_QUALITY_OVERHAUL_REPORT.md`, `docs/PHASE18_FINAL_QUALITY_REVIEW.md`): illustrated island Home with Ohmi, 31 illustrated devices, boosters, crates, worlds, per-kind celebrations, optional music, large-text fixes; economy and campaign unchanged. Art direction provisionally approved by the owner on the OPPO A72. Hardware (2026-12-15): median cold start 556 ms, Home 170 MB PSS (release), no crash in 14 min of recorded play, emulator raster crash not reproduced, one teardown crash fixed; recordings 2–6 and 15 done. Open: recordings 1, 7–14 and frame timing (phone disconnected), debug-key-signed APK only |
| Phase 18.11: Final game feel and emotional polish (owner prompt) | **TECHNICALLY COMPLETE on host renders, awaiting owner visual acceptance** (D-077, `docs/PHASE18_FINAL_REFINEMENT_REPORT.md`): distinct Normal/Hard/Super Hard victories, honest Out of Moves panel, living Home island (turning rotor, lights, falls, clouds), map landmarks and milestone tiers, Ohmi at celebrations and crates, booster tray fix at victory, next-device line fix; 1,139 tests; campaign and economy unchanged. Owner review: victory direction approved; correction pass done (world island reveal, sector art, celebration art fix, failure copy, full-screen evidence; 1,153 tests; APK `7030564`). Final emulator QA (D-078, `docs/PHASE18_FINAL_EMULATOR_QA_REPORT.md`): **run in full on the emulator** (22 scenes, 120 checks passed, 0 failed, eight recordings, 16-min session at a flat 178–183 MB PSS). Fixed: victory stars over the board's last row on phones with insets (`a424e07`), last-life failure copy (`0776dcb`), next-device line at 360 dp (`76d8bb5`); miniature-board renders traced to the test harness. 1,162 tests; APK `99886e8` (debug-key signed). Open: OPPO checks (victory composition at 360 dp, audio, haptics, frame timing), owner decisions on Ohmi's hop and interrupted celebrations, iOS, release signing |
| Phase 18B: Premium UI/UX redesign, game feel and visual quality (owner brief) | **IMPLEMENTED, AWAITING OWNER REVIEW** on `feature/phase-18-premium-quality` (D-079–D-082, `docs/PHASE18B_REPORT.md`): the six reported defects fixed (victory device clipping, status bar contrast, Ohmi over the board, World › Sector › Checkpoint labels, empty rank bar, blurry world art) and redesigned Power Spin machine, crate cinematic from layered art, store purchase panel with a not-enough-coins state, Journey Claim All reveal, achievement emblems, Out of Moves tiles, ten original sounds. Economy, odds, campaign and saves unchanged. 1,417 tests; 10 emulator recordings; release APK `d559b98`. Open: physical-device review (OPPO not used this phase), missing art and audio (`docs/PHASE18B_MISSING_ASSETS.md`), iOS |
| Phase 18C: Premium visual experience, reward presentation and art direction (owner brief) | **PARTIALLY IMPLEMENTED, AWAITING OWNER REVIEW** on `feature/phase-18-premium-quality` (D-083–D-087, `docs/PHASE18C_REPORT.md`): full-screen illustrated Power Spin Generator (balance held until the reveal), Energy Crates on a charging bay, Ohmi's Power Workshop store with a purchase delivery, Device Discovery Lab, Journey Claim All from the Journey pylon, Ohmi acts, NEW badge fix. Economy, odds, prices and saves unchanged. 1,449 tests; 8 emulator recordings + showcase; emulator frame timings; release APK `d7983fa`. Open: Ohmi pose art and 768 px worlds (blocked on reference-image generation), audio, Power Events, victory refinement, physical-device review (`docs/PHASE18C_REMAINING_WORK.md`) |
| Phase 18C Part 2: Completion, visual consistency and final polish (owner brief) | **IMPLEMENTED, AWAITING OWNER REVIEW** on `feature/phase-18-premium-quality` (D-088, D-089, `docs/PHASE18C_PART2_REPORT.md`): Discovery Lab at full resolution and responsive at 6 sizes; Ohmi inside Out of Moves and the +moves energy transfer; Journey pylon charge and burst; Remove Ads card, workshop-counter delivery, no redundant snackbar; CIRCUIT COMPLETE above the panel, prestige fanfares, Super Hard crest; 11 original sounds; Ohmi surprised emote. 1,464 tests; 32 emulator recordings with captured audio; release APK `8f22701` (label Snap Circuit). Blocked: Ohmi pose art and 768 px worlds (no reference-image generation). Physical device unverified |
| Phase 18D: Final premium polish, game feel, Ohmi, milestones, device validation (owner brief) | **IMPLEMENTED AND EMULATOR-VERIFIED, PHYSICAL DEVICE BLOCKED** on `feature/phase-18-premium-quality` (D-090, D-091, `docs/PHASE18D_REPORT.md`): full-screen Sector Complete and World Complete sequences, rising device-chain notes and a 3-2-1 countdown, Ohmi sleepy/encouraging/sway, six original sounds and softer ticks, restored ribbon tails, short-of-coins sheet fix (OK under the gesture bar), cooler Light Mode, map scene fixed. Measured: store hold ≈1.46 s, +5 moves charged once, Journey regression case exact. 1,529 tests; 28 complete emulator recordings; 114.7 s showcase; release APK `5aec1ec` (Snap Circuit, debug key, same signer as 18C2). Economy, levels, saves unchanged. Blocked: every OPPO step (never connected), Ohmi's 12 poses and 768 px islands (regeneration packages in `design-references/phase18d/`) |
| Phase 18D Part 2: Physical OPPO validation and performance | **CLOSED, PHYSICAL VALIDATION DEFERRED BY OWNER** (D-092, `docs/PHASE18D_PART2_REPORT.md`): measured on the OPPO A72: Home Dark 52 → 60 fps, resting Super Hard victory 28.3 → 48.3 fps, gameplay 43.6 → 47.4 fps with long stalls 9.3 % → 3.6 %. Raster caches for the board, HUD, tray, victory panel and backdrop; baked Home night grade; dusk transition; star impacts; loop pulses. 1,574 tests. Release `02f9c95` installed by the owner (owner-reported). Deferred: three-build matrix, Light Mode, cold start, 15–20 min session, audio/haptics, recordings |
| Phase 18E: Multi-energy circuits, flow polish, POWER CHARGE | **IMPLEMENTED ON THE EMULATOR, PHYSICAL CHECKS DEFERRED** (D-093–D-097, `docs/PHASE18E_REPORT.md`): eight energy identities on the logical channels (deterministic, progressive, world palettes, CVD-checked; campaign unchanged), identity connection sounds, break discharge, 250–450 ms victory surge, POWER CHARGE daily rewarded-video event (QA provider only; hidden in release), Ohmi antenna reactions, Campaign Complete halo. Emulator showcase in `build/evidence/phase18e/showcase/`. Open: OPPO checks, real ad provider (owner), reference-conditioned Ohmi poses and 768 px islands |
| Phase 18F: Game feel, Living World, OVERCHARGE | **IMPLEMENTED ON THE EMULATOR, PHYSICAL CHECKS DEFERRED** (F-01–F-21, `docs/PHASE18F_REPORT.md`, `docs/PHASE18F_FINAL_COMPLIANCE.md`). Delivered: Electricity 2.0 (rotation feel, a travelling energy front, discharge), living devices 25–35 % larger, Victory 2.0 moments, the coin-counter rollback fix, the OVERCHARGE win streak (save v12, grants off), Living World on Home, Ohmi beside the board, adaptive music, first-session pacing, and a QA launcher APK. 1,831 tests pass. 180/182 matrix rows are met; VIC-013 is partial and REC-006 is blocked. Release and QA APKs are in `build/evidence/phase18f/final/` (`51bf40d`). Open: the owner decision on OVERCHARGE grants (F-08), OPPO checks, more Ohmi art |
| Phase 18F.1: Final polish, QC, release candidate | **RELEASE CANDIDATE ON THE EMULATOR, PHYSICAL CHECKS DEFERRED** (G-01–G-34, `docs/PHASE18F1_REPORT.md`, `docs/PHASE18F1_FINAL_COMPLIANCE.md`). Delivered: the retry life counter fix, Victory 2.1 with one headline, Ohmi placement and the relieved emote, OVERCHARGE Option B (one Hint per five-win streak, one per day; owner-approved), Sound 2.1, a stronger energy wave, the level-1 Living World step, small-screen fixes, a save-recovery notice, and a release-isolation fix. The recording validator and validated takes replace the corrupted 18F evidence. 1,974 tests pass. Release and QA APKs are in `build/evidence/phase18f1/final/` (`32fe484`), and upgrades from b03d404 (v11) and 51bf40d (v12) were verified. Open: the OPPO checklist, design items from review pass 3, DEV-001/002, and art (handoff only) |
| GitHub sync + iOS handoff | **PUSHED** (D-099). The full project through Phase 18F.1 is on GitHub for an iOS build on a Mac; instructions in `docs/IOS_MAC_HANDOFF.md`. iOS has never been compiled or run (Windows host). Phase 19 not started |

Developer: **ElevateUrBox** (https://elevateurbox.com). App id
`com.elevateurbox.snapcircuit` (Android + iOS). Attribution: **Created by elevateurbox.com**.

## Phase 8 (2026-12-13)

- [x] Economy audit: deterministic simulator (`tool/simulate_economy.dart`),
  report `docs/ECONOMY_SIMULATION_REPORT.md`; GDD §11 prices unchanged.
- [x] Energy Store tab: coin booster packs and lives refill, confirm sheet,
  atomic saved purchases; no real money (D-059).
- [x] Player Profile: badge, rank, lifetime counters; save v3 with migration.
- [x] Collection: locked device detail, badge from detail, completion meter;
  fixed the missing `Material` behind the device detail.
- [x] Gates: format, analyze, **722 tests**, 95.9 % lines; emulator screens
  (light and dark) pass.
- [ ] OPPO A72 review (device not connected).

## Phase 7 (2026-12-13)

- [x] Hub shell with bottom navigation (Home · Levels · Devices; Shop and
  Events arrive with their features, D-058).
- [x] Home Hub: original animated power field, live next-life countdown,
  next device, PLAY, attribution.
- [x] Level Map: preview sheet, locked-level explanation, back to my level.
- [x] Gates: format, analyze, **698 tests**, 95.7 % lines; emulator screens
  (light and dark) and journey pass.

## Phase 6 (2026-12-13)

- [x] Five boosters (GDD §12): unlocks, free allowances, inventory, coins,
  exactly-once ids; Hint and Hammer against the current board; Shuffle proven
  solvable on all 100 levels (D-057).
- [x] Out of Moves recovery in the same attempt (Undo, Free Turn, +5 moves).
- [x] Save v2 (inventory, session counters) with a tested v1 migration.
- [x] Audio: preloaded voices, 2 platform calls per sound, no audio focus,
  coalescing, warm-up. `lib/services` coverage 73 % → 95.1 %.
- [x] Test app id `com.elevateurbox.snapcircuit.test` for device runs.
- [x] Gates: format, analyze, **688 tests**, 95.9 % lines.
- [ ] OPPO A72 profile timing before and after (device not connected).

## Phase 5.5 (2026-12-13)

The owner approved Concept D (refined). Phase 5.5 makes it the real app (D-055).
- [x] `flutter run` opens the Signature splash and menu; map, devices,
  settings and gameplay are bound to the real save. No lab or preview UI in
  production.
- [x] One copy of the design in production modules; the lab renders them.
  Phase 5.1 renderer retired. Save, engine, economy and the 100 levels unchanged.
- [x] Victory settled exactly once, NEXT at once, skippable. Retry −1 life once.
  Pause costs shown. Map cannot bypass unlocks. Boosters visible, inactive.
- [x] Settings persisted (sound, haptics, reduced motion, theme). 17 sounds,
  stopped on leave and app pause.
- [x] Gates: format, analyze, **645 tests**, 96.0 % line coverage, debug APKs
  (production and lab), `flutter run` launch check.
- [x] Emulator: 18-step journey, 28 screens (light and dark), 66.6 s showcase,
  100.5 s persistence recording, profile timings for 9 scenarios (emulator only).
- [ ] Physical Android and iOS (owner hardware/macOS). Booster rules (next
  phase, after owner approval). Merge into `main` (owner).

## Phase 5.4 (2026-12-13)

The owner chose Concept D as the base for refinement. Phase 5.4 refines it in the
isolated design lab (D-054). `main`, gameplay, levels, economy and save are
unchanged (tested).
- [x] Tiles: one neutral idle module, channel colour only when powered, PCB
  traces, steel locked plates. Radius 10 %, readable at 7×7.
- [x] Layout: 85.1–89.0 % board width on 393 and 411 dp phones (tested), with
  no layout shift.
- [x] Devices: 11 distinct silhouettes with off, powered, activation and fault
  states, and a collection detail view.
- [x] Effects and motion: pulses only along engine-connected paths,
  press-then-turn rotation, rapid-tap accumulation, and reduced motion.
- [x] Results never cover the board (the board lifts). NEXT is never disabled.
  Retry deducts exactly one life.
- [x] Menu with progress and attribution, a 100-level power-network map with
  sectors and milestones, and restyled secondary screens.
- [x] 17 original synthesised sounds balanced by RMS, a voice cap, and tested
  settings.
- [x] Evidence in `build/evidence/phase5_4/` (local): 62 screenshots,
  28 before/after sheets, 4 recordings, the width table, and profile timings
  (emulator only).
- [x] Gates: format, analyze, 631 tests, debug APKs (production and lab). iOS
  pending (needs macOS).
- [ ] Owner approves Concept D (refined), and decides on illustrator, audio
  and a physical-device measurement. Phase 6 stays blocked.

## Phase 5.3 (2026-12-13)

None of Concepts A, B and C was approved. Concept D, "SNAP CIRCUIT Signature",
is added to the isolated design lab (D-053). It combines A's saturated colour,
B's activation effects and C's readability. Production gameplay on `main` is
unchanged.
- [x] Board and tiles: saturated bevelled tiles in a navy tray, with ivory
  traces and pads. Energy runs in a dark casing and propagates by flow depth.
  All tile states are covered. Channel badges identify channels without colour.
- [x] Eleven original procedural devices that animate their function, and five
  boosters with six slot states.
- [x] HUD with a moves charge ring (MOVES / LOW / LAST MOVE / NO MOVES) and a
  live objective.
- [x] The board stays fixed under every overlay.
- [x] A staged, skippable victory with the real reward.
- [x] Failure, then retry, with a real heart-loss order.
- [x] Splash, menu, map, collection, settings, pause and out of lives.
- [x] Lab: switch A/B/C/D, light and dark, any level, a previews catalogue,
  sound and haptics, and reduced motion. 13 original synthesised sound effects.
- [x] Evidence in `build/evidence/phase5_3/` (local): 56 screenshots, 12 A/B/C/D
  comparisons, 4 real gameplay recordings (emulator, silent) and a profile
  timing run.
- [x] Gates: format, analyze, 564 tests (414 existing + 150 new).
- [ ] Owner reviews Concept D, and decides on device art and audio sourcing.
  Phase 6 stays blocked.

## Phase 5.2 (2026-12-12)

Visual approval is now a mandatory gate. Three materially different art directions
are implemented in an isolated, playable design lab (D-052) on the branch
`design/phase-5.2-concepts`; production gameplay on `main` is unchanged.
- [x] A Industrial Precision, B Electric Neon, C Premium Modern Casual. Each has
  tiles, conductors, eleven devices, the HUD, a five-booster toolbar preview, and
  victory, failure and heart-loss states, in light and dark.
- [x] The lab uses real campaign levels, the real engine and Flame. It is playable
  with `flutter run -t lib/design_lab/main.dart`.
- [x] Evidence: 57 screenshots, 19 side-by-side comparisons and a rendering-cost
  run in `build/evidence/phase5_2/` (local).
- [x] Gates: format, analyze, 414 tests.
- [ ] Owner selects a concept. Then the selected concept is iterated until approved,
  then ported to production. Phase 6 stays blocked.

## Phase 5.1 (2026-12-12)

The visual and game-feel overhaul is complete. See
`docs/PHASE5_1_VISUAL_OVERHAUL_REPORT.md` and D-048 to D-051.

- [x] L16 clipping fixed: the whole assembly is centred by its visual bounds. A
  regression test covers 100 levels × 6 viewports.
- [x] Two tile treatments were implemented and compared on device. Precision Plate
  ships.
- [x] New devices, lock, empty cells, conductors and effects.
- [x] Magnetic snap rotation.
- [x] Compact HUD with heart-loss feedback.
- [x] Contextual tutorial guide.
- [x] Victory sequence with coin flight, skippable.
- [x] Docked failure card.
- [x] Reserved booster region.
- [x] Gates: 392 tests, emulator integration tests, campaign valid, debug APK.
  Evidence is in `build/evidence/phase5_1/` (local).

## Phase 5 (2026-12-12)

- [x] `lib/game/board/`: `CircuitBoardGame` (Flame) renders a `GameSession` and
  forwards taps; it owns no rules. Includes:
  - `BoardLayout`: 90 % width, square tiles, terminals kept on screen, 3×3 to 7×7;
  - `PowerView`: power read from `CircuitAnalysis` only;
  - `TileComponent`: eased quarter turns, so rapid taps queue; power fade staggered
    by flow depth; travelling beads; lock and cross refusal; win flourish;
  - procedural painters for tiles, the lock, the source and lamp/fan/robot/battery;
  - `TileRaster` cache for resting tiles (D-046).
- [x] `lib/features/gameplay/`: `GameplayScreen` (resume, start, win settles once,
  out of moves → retry costs a life, restart confirmation, no lives, theme toggle,
  flush on background), HUD, result panels, tutorial captions, board semantics.
  `PlayerController.play` gives synchronous rotations with write-behind saves (D-045).
- [x] U-4 resolved: light conduits use an ink band (D-044). The skipped contrast test
  is enabled unchanged, and `board_style_test.dart` adds per-surface, per-channel
  checks. Channel symbols give identity without colour.
- [x] `WitnessPlanner` revalidates stored solutions against the live board, locks,
  solvedness and moves left (D-047).
- [x] Phase 0 smoke screen removed; the app opens into gameplay until Phase 6.
- [x] Device evidence: 13 screenshots, a 41.7 s real recording, and an emulator
  performance report (`docs/PHASE5_REVIEW.md`). 60 FPS is **not** demonstrated:
  the emulator's raster floor equals the game's.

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

## Latest validation (2026-12-12, Phase 5.1 tree)

| Check | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed .` | ✅ 0 changed |
| `flutter analyze` | ✅ No issues found |
| `flutter test --coverage` | ✅ 392 passed, 0 skipped. Lines 97.8 % overall; `game/board` 97.2 %, `features/gameplay` 95.6 % |
| Integration tests (emulator-5554, API 37) | ✅ `app_smoke_test`, `save_persistence_test`, `visual_evidence_test`, `phase5_1_evidence_test` (19 screenshots), `performance_test` (profile), `gameplay_recording_test` (62.9 s recording) |
| `flutter build apk --debug` | ✅ `build/app/outputs/flutter-apk/app-debug.apk` |
| Campaign validation | ✅ 100/100 valid; `generate --check` reproducible (no campaign changes) |
| Architecture guard | ✅ pure modules unchanged; `lib/game/board` is rendering (Flame) by design |
| Application identifiers | ✅ unchanged |
| iOS build/runtime | ⏳ PENDING: requires macOS |
| Physical-device performance | ⏳ PENDING: no device available (O-5) |

## Unresolved issues / caveats

| # | Issue | Action |
|---|---|---|
| U-1 | iOS runtime validation **PENDING**: not built or run (icons and launch screen edited, untested on device) | Mac verification (`docs/SETUP.md` §7) |
| U-2 | CI never executed (no remote, by decision) | When a remote is approved |
| U-3 | Android 16+ ignores the portrait lock on ≥ 600 dp | Adaptive layout (`LayoutTokens.maxContentWidth`) |
| U-4 | ~~Light-theme coloured tiles + white conduits fail 3:1~~ **RESOLVED** in Phase 5 (D-044); test enabled unchanged | — |
| U-8 | O-1 to O-4 were addressed by Phase 5.1. Still open: physical-device FPS (the emulator shows board raster near 15 ms p50, report §6), sound and haptics, TalkBack walk-through | Physical device; Phases 8–9 |
| U-5 | Intermittent cold-start black frame (seen once, right after install, debug build; not reproduced) | **Release validation task:** profile/release build cold starts on the emulator and a physical device |
| U-6 | In-app SVG rendering of the masked logo undecided | D-029 when the first logo screen is built |
| U-7 | Trademark clearance search **PENDING** | Owner action before registration |

## Pending decisions

Gameplay and economy decisions are settled by GDD v1.0 (provisional balancing
defaults). Persistence is decided (D-041). Still open: in-app logo rendering
(D-029, Phase 6) and the remote repository (D-017). Production
ad configuration, store accounts and trademark clearance remain owner release gates.

## Latest validation (2026-12-13, Phase 6)

| Check | Result |
|---|---|
| Format / analyze | ✅ 0 changed / No issues found |
| `flutter test --coverage` | ✅ 688 passed; 95.9 % lines (`lib/services` 95.1 %) |
| Integration (emulator-5554, profile, test id) | ✅ `phase5_5_perf_test` × 3 |
| Physical device | ⏳ OPPO A72 not connected this session |

## Latest validation (2026-12-13, Phase 5.5 branch)

| Check | Result |
|---|---|
| Format / analyze | ✅ 0 changed / No issues found |
| `flutter test --coverage` | ✅ 645 passed; 96.0 % lines (`lib/services` 73 %, backlog B-9) |
| Integration (emulator-5554) | ✅ `phase5_5_journey_test`, `phase5_5_screens_test`, `phase5_5_showcase_test`, `phase5_5_perf_test` (profile), `save_persistence_test` |
| Debug APKs | ✅ production and `-t lib/design_lab/main.dart` |
| iOS / physical device | ⏳ PENDING (owner decision: until hardware or macOS is available) |

## Latest validation (2026-12-13, Phase 9)

| Check | Result |
|---|---|
| Format / analyze | ✅ 0 changed / No issues found |
| `flutter test` | ✅ 770 passed |
| OPPO A72 (test id, `--keep-app-running`) | ✅ `phase5_5_screens_test` (40 captures), ✅ `phase9_daily_test`; ⏳ boosters, perf and memory (the phone disconnected) |

## Latest validation (2026-12-14, Phase 17)

| Check | Result |
|---|---|
| Format / analyze | ✅ 0 changed / No issues found |
| `flutter test` | ✅ 1,051 passed |
| Campaign | ✅ `assets/levels` unchanged; `generate_campaign.dart --check` reproducible |
| Emulator (Pixel 10 API 37) | ✅ `phase17_showcase_test` 4/4, `phase5_5_perf_test` (compared with baseline) |
| Android release APK | ✅ 56.1 MB, no new permissions |
| OPPO A72 | ⏳ not connected |

## Next step

Owner review of Phase 17 and the decisions in its report §10; then
17.3 (gameplay feel) and 17.7 (events, profile, achievements), per
`docs/DEVELOPMENT_ROADMAP.md`. The branch is local only (no push,
no merge into `main`).
