# Phase 17 Continuation Report: Owner Decisions and Visual Overhaul (D-073)

_Branch `feature/post-5.5-commercial-development`, local only (no push, no
merge, nothing published, no money spent). Continues
`docs/PHASE17_PREMIUM_COMMERCIAL_EXPERIENCE_REPORT.md` from `296bb3c`._

## 1. Summary

The owner's continuation brief approved P9, the 48 cosmetics, and keeping
the Journey and Spin values. It kept Power Deals in test-store mode and
made the visual overhaul the priority. This phase delivers:

- **P9:** 57 later levels re-derived from their proven optimum. Each
  keeps its puzzle, id, seed and difficulty class. Levels 1–100 are
  byte-identical, and saved attempts keep their budget.
- **Looks shop (17.9):** 48 coin-only items with live previews, buy once,
  equip and unequip, an unlock celebration and world-skin progression.
  Save v10 adds them with a migration that leaves balances untouched.
- **Profile and achievements (17.7):** a player card in the equipped
  frame, 8 achievements with bronze, silver and gold metal medals,
  emblem tokens and a record book. Event cards gained depth, a flowing
  progress bar and bobbing ready crates.
- **Gameplay feel (17.3):**
  - tiles lift off their socket with a shadow and land with a snap flash;
  - powered conductors crackle;
  - the tray rim charges as receivers light;
  - an ambient backdrop sends current along the traces and drifts motes.
- **Rewards (17.4):** Journey coins fly into a rolling counter. Energy
  Crates charge, rattle, burst and raise their contents, with the chime
  and haptic on the burst. The recording review showed that CLAIM ALL
  saved once per node, so the counter stepped through several balances.
  It is now one saved command that pays exactly what single claims pay.
- **Events (17.7):** event cards gain depth, a shimmer flows along the
  progress bar, and a ready crate bobs.
- **Home (17.2):** a shine on PLAY and the equipped frame on the badge,
  on top of the existing animated laboratory.
- **Art direction (17.1):** `docs/PHASE17_ART_DIRECTION.md`. It is an
  honest statement of what is code-drawn, plus a precise production
  specification for the illustrations that need an artist.
- **Economy:** re-simulated with the Looks shop as a sink.
- **P2:** explained below and **not implemented**.

Every new effect is visual only. A reward is saved before it moves,
screen readers hear real amounts, and reduced motion turns ambient motion
off.

## 2. Owner decisions applied

| Decision | Done |
|---|---|
| P9 by correcting budgets and stored solutions, not regenerating | `tool/apply_budget_corrections.dart` rewrote 41 segments (content version 3). 57 levels changed: solution, cost, budget, stars, metrics and validation. Puzzle, id, number, seed and difficulty class are unchanged. |
| Keep levels 1–100 unchanged | `campaign_v1.json` is untouched, and the level 1–100 hash test passes. |
| Preserve ids, topology, history and progression; never invalidate an active attempt | The topology fingerprint uses the original witness, so later segments regenerate identically. An attempt keeps the budget it started with (`p9_budget_corrections_test.dart`). Best stars are never recomputed. |
| Revalidate the affected levels and the whole campaign | `validate_campaign_v2 --all`: **10,000 levels, PASS** (799 s). The validator independently re-proves every corrected optimum with a 1,000,000-node cap. `generate_campaign_v2 --check`: see §5. |
| Explain P2 before changing gameplay | §3. Not implemented. |
| Keep Journey and Spin values | Unchanged |
| Re-run the economy after cosmetics | `docs/PHASE17_ECONOMY_REPORT.md` (§6) |
| Implement all 48 coin-only cosmetics | §4 |
| Power Deals test-store only | Unchanged: debug test store only, release has no store |
| No paid artist, no spending | Nothing commissioned. The specification is in `PHASE17_ART_DIRECTION.md` §5. |

### 2.1 P9 in numbers

Examples: level 2,060 went from 28 taps / budget 31 to **7 / 9**; 6,217 from
26 / 29 to **6 / 9**; 127 from 25 / 28 to **13 / 16**; 8,329 from 32 / 35 to
**30 / 32**.

The difficulty class and ribbon are unchanged. Fifteen corrected levels
(optimum ≤ 12 taps) remain easier than their slot. Fixing that needs
regeneration, which the owner did not choose. They are listed in
`tool/campaign/budget_corrections.dart`.

## 3. P2 explained (not implemented)

**What P2 is.** From the master tier on (levels 5,001–10,000), the
standard wave slot would stop using 4×4 boards. It would draw only from
5×5 and 6×6 (`profileFor`: `Wave.standard => late ? [4, 5, 6]` becomes
`[5, 6]` from master on).

**Exact scope today.**
- **495 levels** in segments 51–100 are standard-slot 4×4 boards: 241 in
  master and 254 in endgame.
- The complex and expert tiers (1,001–5,000) would keep their 392 4×4
  standard levels unless the change is extended.

**What it would change.**
1. **Gameplay:** those 495 levels become new, larger puzzles. The audit
   estimates the late mean solution length rises by about 1 tap and the
   standard-slot spikes shrink. Board size is the strongest driver of
   taps (§4.1 of the audit).
2. **Owner rule:** it touches "no boards enlarged by level number". Size
   would then depend on the tier, not only on the wave slot. That is the
   reason it needs your decision.
3. **Content:** it cannot be a budget correction like P9. The puzzles
   themselves change, so the affected segments (up to 50 files) must be
   regenerated. The changed size sequence also shifts the
   duplicate-fingerprint set, so every later level in those segments may
   change too.
4. **Saves:** level ids and numbers stay the same, but a saved best-star
   record for a regenerated level would then refer to a different puzzle.
   Before launch that only affects test devices. An attempt in progress
   on a regenerated level must be discarded or kept on its saved board.
   The save stores the board, so it can be kept.
5. **Validation:** a full `validate_campaign_v2 --all`, a regenerated
   determinism check, and new difficulty and validation reports.
   Generation time grows: 5×5 and 6×6 boards cost more seeds.
6. **Economy:** no direct change (rewards do not depend on size). Longer
   late levels mean slightly more booster use and coins spent.
7. **Small screens:** unaffected, since 6×6 already appears throughout.

**Recommendation.** If the late game should be steeper, the audit's P1
and P3 stay inside the current rules and should come first. P2 only if
you accept tier-based board sizes. Nothing has been changed.

## 4. Looks shop and skin management (17.9)

| Category | Items | Price | Unlocks |
|---|---|---|---|
| Profile frames | 10 | 500 | level 20 |
| Energy palettes | 8 | 800 | level 50 |
| Board themes | 6 | 1,500 | level 100 |
| Victory effects | 4 | 2,500 | level 250 |
| World skins | 20 | 5,000 | on reaching the world |

- **Purchase:**
  - bought under the deterministic transaction id `cosmetic:<id>` in the
    same saved state change as ownership, so a repeat or a retry never
    charges twice;
  - buying equips the item;
  - rejections are locked, already owned, can't afford and not owned.
- **Save v10:** `cosmetics {owned, equipped}`. The v9→v10 migration adds
  an empty set and leaves the wallet as it was. A fixture round-trips,
  and invalid ids or slots are rejected.
- **No advantage:**
  - board themes and world skins restyle materials and tint;
  - energy palettes reorder the same six accessible channel colours;
  - channel symbols, shapes, rules, budgets and rewards never change;
  - every board × world × palette combination passes the contrast tests
    in Light and Dark.
- **Where looks show:**
  - board, tray and backdrop tint in gameplay;
  - the CIRCUIT COMPLETE effect (storm, confetti, rings, stars);
  - the profile badge on Profile and Home.
- **Shop flow:**
  1. the Store banner opens the shop;
  2. five tabs with owned counts;
  3. a sheet with a large animated preview;
  4. the existing purchase confirmation;
  5. the NEW LOOK UNLOCKED celebration.

## 5. Campaign checks

| Check | Result |
|---|---|
| `validate_campaign_v2 --all` | 10,000 levels PASS (`build/evidence/phase17/p9_validate_all.txt`) |
| `generate_campaign_v2 --check 2-99` | All 98 segments reproducible (`p9_generator_check.txt`); `generate_campaign --check` (levels 1–100) also matches |
| Level 1–100 hash test, `campaign_10000_save_test` | Pass |
| Proven-minimal share | 98.6 % → **99.2 %** (9,920 levels) |

## 6. Economy with cosmetics

`docs/PHASE17_ECONOMY_REPORT.md` now includes the Looks shop as a sink.

- **Average player:** could own every look unlocked so far from about
  level 2,500. At level 10,000 the whole catalogue leaves 194,104 coins.
- **Struggling player:** also from about level 2,500, leaving 118,237.
- **Expert player:** from about level 1,000.
- **Booster lover:** spends on boosters first and never affords the full
  unlocked set at a checkpoint. That is fine, because looks are optional
  and confer nothing.

The full catalogue equals 26 % (Expert), 40 % (Average) and 52 %
(Struggling) of the median balance at level 10,000. It reduces the
surplus, it does not remove it. The Journey and Spin values are unchanged, as
instructed.

## 7. Tests and gates

| Gate | Result |
|---|---|
| `dart format --set-exit-if-changed` | 0 changed |
| `flutter analyze` | No issues |
| `flutter test` | **1,084 tests pass** (1,051 at the start of the continuation) |
| Device tests (emulator, isolated test id) | `phase17_looks_test.dart` 2/2 (screenshots `looks_01…14`); `phase17_recording_test.dart` live tour; profile-mode `phase5_5_perf_test` |
| Release APK | `flutter build apk --release`: 56.7 MB, copied to `build/evidence/phase17/snap_circuit_phase17_continuation_release.apk` (SHA-256 `5b9463985b1c25950250539d4d269996bd4651be6a8e1a889492334d7e7806ae`) |

New tests:
- cosmetics catalog and rules;
- contrast for every look combination;
- the Looks shop end to end;
- save v10;
- achievements;
- P9 corrections;
- board feel;
- the rolling counter;
- the crate burst cue.

## 8. Visual evidence

Everything is in `build/evidence/phase17/` (gitignored), captured on the
Pixel 10 API 37 emulator.

| Capture | Files |
|---|---|
| Looks shop, tabs, sheet | `looks_01_store_banner` … `looks_05_sheet` |
| Purchase celebration | `looks_06_unlocked` |
| Home with the equipped frame | `looks_07_home_frame` |
| Profile and achievements | `looks_08_profile`, `looks_09_profile_records` |
| Journey coins in flight, rolled counter | `looks_10_journey_flight`, `looks_11_journey_rolled` |
| Equipped board, palette and world in play; a tile mid-turn; victory | `looks_12_skin_board`, `looks_13_mid_turn`, `looks_14_skin_victory` |
| Recording (148 s, 540 px H.264) | `phase17_continuation_recording.mp4`: startup, the living Home, CLAIM ALL with coins in flight and the rolling counter, level 263 with the walnut board, sunset energy and world skin (lift, snap, crackle, backdrop), victory, the Looks shop, buying Gold Contact, the celebration. Stills in `stills/` |

## 9. Performance (17.10)

Profile mode on the Pixel 10 API 37 emulator, `phase5_5_perf_test`:
the Phase 17 baseline (`9d4b03e`, a separate worktree) against this
build. The emulator renders in software, so absolute numbers are far
above a phone's. Only the comparison means anything. Logs:
`perf_profile_base_drive.log`, `perf_profile_after2_drive.log`.

| Scenario | Build p95 (ms) | Raster p95 (ms) | Total p50 (ms) | Total p95 (ms) | Frames over 16.7 ms |
|---|---|---|---|---|---|
| menu_idle | 2.6 → 3.3 | 20.8 → 25.0 | 24.4 → 26.6 | 37.4 → 48.6 | 40 % → 55 % |
| board_small_l1_idle | 5.5 → 6.9 | 18.6 → 18.8 | 22.9 → 22.1 | 26.4 → 27.8 | 28 % → 22 % |
| board_7x7_l100_idle | 8.5 → 8.6 | 21.1 → 19.4 | 26.6 → 23.9 | 40.3 → 31.5 | 39 % → 26 % |
| board_multichannel_l41_idle | 6.3 → 6.0 | 18.0 → 18.6 | 23.1 → 22.3 | 27.1 → 27.9 | 25 % → 25 % |
| rapid_taps_7x7_l100 | 9.4 → 9.9 | 22.6 → 26.4 | 24.5 → 25.9 | 41.7 → 51.1 | 34 % → 39 % |
| victory_l1 | 7.5 → 9.1 | 19.2 → 20.2 | 23.2 → 23.2 | 28.5 → 30.8 | 22 % → 28 % |
| level_transition_next | 5.3 → 5.3 | 18.3 → 19.0 | 23.3 → 22.2 | 25.7 → 26.9 | 26 % → 30 % |
| repeated_retry_l2 | 6.5 → 8.0 | 18.9 → 19.3 | 23.3 → 23.0 | 28.9 → 30.6 | 28 % → 29 % |
| map_scroll | 6.3 → 7.3 | 18.5 → 19.7 | 22.9 → 23.7 | 27.4 → 29.7 | 22 % → 31 % |
| rapid_taps_7x7_l100_no_audio | 6.8 → 8.9 | 19.0 → 20.6 | 23.8 → 26.3 | 29.0 → 40.2 | 25 % → 35 % |

Reading it:

- **Board idle, transitions, retry and map:** within run-to-run noise
  (±2 ms). The 7×7 idle board improved. The crackle, the backdrop and the
  lifted tile cost nothing measurable.
- **Home idle costs more** (p50 +2.2 ms) because the Home is now alive:
  the PLAY shine and the equipped frame. Two fixes came out of this
  measurement:
  - `8439ad1` animates the shine only during its sweep, in its own layer;
  - this phase also clips inside the shine painter, so an idle frame
    records nothing.
  With the shine switched off entirely, Home idle measured p50 26.0 ms,
  within 0.6 ms of the build with it, so what remains is the ambient lab
  (D-060).
- **Rapid taps** vary a lot between emulator runs. The no-audio scenario
  measured p95 30.1, 40.2 and 85.0 ms in three runs of the same code, and
  29.0 ms on the baseline. Treat it as unresolved until it is measured on
  the OPPO, where the GPU is real.

## 10. Still open, with specific blockers

- **OPPO A72 hardware checks.** The phone was not connected during this
  phase (`adb devices` lists only the emulator). Queued with the test id
  and `--keep-app-running`:
  - `phase17_showcase_test` and `phase17_looks_test`;
  - profile-mode `phase5_5_perf_test`;
  - device voices and the crate chime on the speaker;
  - the Spin wheel at 60 Hz;
  - rapid tapping and memory.
- **Hand-painted illustration** (Home backdrop, world vignettes, device
  heroes) needs a human artist. The owner chose not to fund one now. The
  specification is ready. The current art is original code-drawn vector
  and is not presented as commissioned illustration.
- **P2** awaits an owner decision (§3).
- **Fifteen P9 levels** remain easier than their slot. Only regeneration
  would fix them, and that is an owner decision.
- **Publication blockers** are unchanged from Phase 15: upload key, store
  listing, production IAP and a receipt verifier, privacy review, and
  iOS verification on macOS.

## 11. Commits

All on `feature/post-5.5-commercial-development`, local only, oldest first.

| Commit | Message |
|---|---|
| `71b64ea` | feat: P9 budget corrections for 57 levels with a proven cheaper optimum |
| `7206da6` | feat: Looks shop with 48 cosmetics, save v10 and redesigned Profile |
| `5ec065a` | feat: tactile board feel with lift, snap, crackle and charging tray |
| `8f9e32c` | feat: flying coin rewards, rolling counters and staged crate opening |
| `0e4d570` | feat: Home play shine and equipped frame on the profile badge |
| `07333a0` | feat: ambient gameplay backdrop with running traces and drifting motes |
| `cadd1e6` | fix: device-review fixes for looks celebration, journey flight and medals |
| `464ef05` | docs: rerun Phase 17 economy simulation with the Looks shop as a sink |
| `4d15f28` | docs: Phase 17 art direction and asset production specification |
| `a9e6b43` | feat: time the Energy Crate chime and haptic to the lid burst |
| `8439ad1` | perf: animate the PLAY shine only during its sweep, in its own layer |
| `1c74af6` | feat: event cards with depth, flowing progress and bobbing ready crates |
| `176b7ce` | fix: claim all Journey rewards in one saved command |
| `5b28d56` | test: steadier live tour for screen recording |

The docs commit that closes this report follows them.
