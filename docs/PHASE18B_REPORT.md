# SNAP CIRCUIT — Phase 18B report: premium UI/UX, game feel and visual quality

_2026-12-19 · branch `feature/phase-18-premium-quality` · last code
commit `d559b98` · not pushed, not merged, not published · Phase 19 not
started_

## 1. Summary

Phase 18B fixed the six defects the owner reported and rebuilt the reward
moments around one shared system that shows **exactly what the save
gained**:

- Victory, HUD and Out of Moves device rows never clip or drop a device
  (1–8 devices, grouped or +N when needed).
- Status and navigation bar icons follow the surface under them, in both
  themes and over dark overlays.
- Ohmi's whole animation envelope stays off the board at victory and Out
  of Moves.
- One World › Sector › Checkpoint hierarchy in every label (presentation
  only; no progression data, thresholds or saves changed).
- The profile rank bar shows its fill.
- World islands decode at full resolution (the World 2 "blurry" report).

New: a layered Power Spin machine, a cinematic Energy Crate opening from
separate base and lid art, a premium store confirmation with a "not
enough coins" state and a purchase celebration, a consolidated Journey
Claim All reveal, illustrated achievement emblems, illustrated Out of
Moves recovery tiles, and ten original synthesised sounds.

Economy, reward probabilities, level generation, puzzle mechanics, save
format and real-money flows are unchanged. No ads, no payments, no
dependencies added.

## 2. Commits (on top of `af1025f`)

| Commit | Change |
|---|---|
| `d925570` | Destination devices always render whole at victory, HUD and failure |
| `3f9f73e` | Ohmi's animation envelope never covers the board |
| `84025b1` | Status and navigation bar icons follow the surface under them |
| `e1cefb0` | One World > Sector > Checkpoint hierarchy in every label |
| `2d69fda` | Rank progress bar shows its fill |
| `92edb61` | Home place line stays on one line at large text sizes |
| `95a1575` | Shared reward reveal and the Power Spin machine (D-079) |
| `afb36fd` | Cinematic Energy Crate opening from layered art (D-080) |
| `9828f70` | Premium store purchase panel and celebration (D-081) |
| `9f43802` | Journey Claim All gets one consolidated reveal |
| `6316291` | Distinct achievement emblems on the profile |
| `eae780e` | Illustrated Out of Moves recovery tiles |
| `4ad2dc4` | World islands decode at full resolution (D-082) |
| `163f4d5` | Spin prize count on a plate; runtime scene choice for recordings |
| `d559b98` | Reward scenes fully opaque once in |

## 3. Root causes of the reported defects

| Report | Root cause | Fix |
|---|---|---|
| L268/L269: 4th device cut by MOVES; 5-device wins show fewer | `SigDeviceView` paints 1.3× its `size`, but the row budgeted `size`; a horizontal `SingleChildScrollView` clipped silently and `.take(6)` dropped devices | Pure planner `SigDeviceStripPlan`: preferred size → shrink to a minimum → group identical (×n) → +N chip; budget uses the painted size |
| Status bar icons unreadable | The startup intro set light icons through an `AnnotatedRegion`; nothing replaced it afterwards | App-wide region from the theme (`SigSystemBarsRegion`), dark overlays wrap their own; transparent edge-to-edge bars; iOS `statusBarBrightness` set (not verified on iOS) |
| L140: Ohmi covers tiles at Out of Moves | Ohmi peeked 68.6 dp above the panel while the result lift cleared only the panel; at victory, 35.8 dp plus the hop above the stars | Lift clears the panel plus Ohmi's measured peek; victory Ohmi sits inside the panel's envelope |
| Sector vs checkpoint confusion | Levels 1–100 said "Sector N" for a 10-level unit, levels ≥101 for a 100-level unit | Labels only: World › Sector (100) › Checkpoint (10); milestone save keys unchanged |
| Rank bar "22 STARS TO GRID ARCHITECT" empty | The fill sat in a `Container` whose alignment loosened constraints: zero height | `heightFactor: 1` |
| Wins = 0 after 139 levels | Not a product bug: the QA fixture seeded progress without `PlayerStats`. Real wins increment at `player_state.dart:278` (replays included). No statistic was invented | Documented |
| World 2 looks blurry | World unlock drew a 224 px decode across ≈620 physical px (≈2.8×) | Decode at the art's full 384 px; sharper still needs 768 px art (missing artwork A2) |

## 4. Status by brief section

Classifications: **IMPLEMENTED AND VERIFIED** (host tests and emulator
where recorded) · **REQUIRES PHYSICAL DEVICE REVIEW** · **PARTIALLY
IMPLEMENTED — MISSING ARTWORK / MISSING AUDIO** · **BLOCKED** ·
**REQUIRES OWNER DECISION**.

| § | Item | Status |
|---|---|---|
| 4 | Victory/HUD/failure device rows, 1–8 devices, 320–430 dp, both themes | IMPLEMENTED AND VERIFIED (197 layout tests measure rendered rects against MOVES; emulator victory recording). REQUIRES PHYSICAL DEVICE REVIEW at 360 dp on the OPPO |
| 5 | Status bar contrast, edge-to-edge | IMPLEMENTED AND VERIFIED on host and emulator. iOS styling prepared, **not verified on iOS** |
| 6 | Ohmi never covers the board | IMPLEMENTED AND VERIFIED (envelope tests; emulator Out of Moves at L140) |
| 7 | Progression hierarchy | IMPLEMENTED AND VERIFIED (boundary levels 1…10000 tested). No progression data, thresholds or saves changed |
| 8 | Power Spin machine | IMPLEMENTED AND VERIFIED: 4.23 s run (charge, wind-back, turn, overshoot, settle), tick per spoke, pointer kick, exact landing on the saved section, SKIP and reduced motion, prize lifts out with the saved delta. Odds unchanged. Emulator: lives-full spin showed +40 coins (the authoritative outcome). Ohmi is **not** in the spin sheet: PARTIALLY IMPLEMENTED — MISSING ARTWORK (A1 poses). Haptics: REQUIRES PHYSICAL DEVICE REVIEW |
| 9 | Store purchase | IMPLEMENTED AND VERIFIED: confirmation with product art on a pedestal and balance → price → after; NOT ENOUGH COINS state; one-decision guard; 1.5 s self-collecting celebration. Store list layout itself unchanged: PARTIALLY IMPLEMENTED — MISSING ARTWORK (A3, A4) |
| 10 | Energy Crate cinematic | IMPLEMENTED AND VERIFIED: base and lid layers (no stretched open-crate image), drop and landing, charging seam light and arcs, latch jolt, lid lift, contents rise; Spark/Charge/Surge 2.1/2.6/3.2 s; cues once; skip; reduced motion; emulator light and dark |
| 11 | Shared reward presentation | IMPLEMENTED AND VERIFIED for coins (curved flight to the coin counter). Boosters and lives have no on-screen destination counter in these screens, so they collect in place: PARTIALLY IMPLEMENTED |
| 12 | Journey Rewards | Claim All consolidated reveal IMPLEMENTED AND VERIFIED (emulator: 26 rewards, 1,500 → 1,860, one reveal, +360). Track visuals unchanged: PARTIALLY IMPLEMENTED — MISSING ARTWORK (A6) |
| 13 | Profile and achievements | Distinct emblems and rank bar IMPLEMENTED AND VERIFIED. Medal frames: MISSING ARTWORK (A5). Wins = 0 explained (§3) |
| 14 | Out of Moves | IMPLEMENTED AND VERIFIED: booster art, owned counts (×n, FREE), coin price on +5 Moves and paid boosters, unavailable dimmed and announced; last-life wording and heart crack from Phase 18 kept |
| 15 | Victory polish | Device row fixed (§4); no further victory changes in 18B (direction approved in Phase 18.11) |
| 16 | Unlocks, World 2 blur | Root cause fixed in code; full sharpness: MISSING ARTWORK (A2). Unlock badges: MISSING ARTWORK (A7). REQUIRES PHYSICAL DEVICE REVIEW |
| 17 | Home and navigation | Place line large-text fix. Badges, launcher icon: not changed in 18B (icon is the approved Concept A, D-060) |
| 18 | Ohmi personality | PARTIALLY IMPLEMENTED — MISSING ARTWORK (A1): Ohmi points and cheers at crates, cheers at major reveals |
| 19 | Microinteractions | Pointer kick, reactor breath, pedestal bob, crate idle seam glow, tile press states. More would follow the new poses and art |
| 20 | Sound and haptics | Ten new original sounds wired (spin charge/tick/landing, crate land/charge/latch/open, reveal, purchase, collect) with haptic mapping. Remaining cues: PARTIALLY IMPLEMENTED — MISSING AUDIO (S1–S6). Feel: REQUIRES PHYSICAL DEVICE REVIEW |
| 21 | Performance | Emulator: 11 scene runs, zero error lines, no ANR. World rasters +≈7.8 MB. Frame timing and memory on a phone: REQUIRES PHYSICAL DEVICE REVIEW |
| 22 | Missing artwork document | Done: `docs/PHASE18B_MISSING_ASSETS.md` (prompts included) |
| 23 | Interrupted cosmetic celebrations | Accepted by the owner as a known limitation: a celebration interrupted by a kill does not replay its unseen cards (milestones are saved before showing, D-065). No save migration |
| 24 | Responsive and regression | 320–430 dp for device rows, 320/412 for reveals, 360 store panel, 390 spin; both themes. 1,417 tests pass. Full 320–430 sweep of every new screen: partial |
| 25 | Evidence | Host renders and 10 emulator recordings (§6). The 24 recordings and before/after folders 01–15 were not all produced: PARTIALLY IMPLEMENTED |

## 5. Owner decisions and notes

- **Figma AI credits:** six generations used from the included credits
  (none bought). The next art (A1–A7) needs more; A1 needs the Ohmi
  image as a reference.
- **Store "not enough coins":** unaffordable packs now open the panel
  instead of being dead buttons (D-081). Reversible if the owner prefers
  disabled buttons.
- **Crate flow:** COLLECT now returns straight to the events sheet; the
  old in-sheet DONE step is gone (D-080).
- Still open from Phase 18: Ohmi's hop, release signing, iOS.

## 6. Evidence (local, gitignored)

| Path | Content |
|---|---|
| `build/evidence/phase18b/snap_circuit_phase18b_d559b98_release.apk` | Release APK at `d559b98`, 61.2 MB, SHA-256 `dc0436f36cf5b2f807dc524eec6fc9c5a8162b0a84d59feb85440df5e87aa30e`, debug-key signed |
| `build/evidence/phase18b/emulator/video/` | Pixel 10 API 37 emulator, real time, test app id: `spin`, `crate`, `store`, `journey` (light and dark), `failure` and `victory_normal` (light). The four light runs used the first scenes APK, before the count plate (`163f4d5`) and opaque backdrop (`d559b98`) fixes; the dark runs and failure/victory include them |
| `build/evidence/phase18b/emulator/frames/` | Frames pulled from the recordings |
| `build/evidence/phase18b/host/{05_failure,07_store,08_spin,10_crates,11_profile}/` | Host-rasteriser renders written by the widget tests (`--dart-define=EVIDENCE_OUT=…`): design aids, not device evidence |

Not used: the physical OPPO A72 (excluded for this phase). Nothing was
installed on a real phone.

## 7. Validation

| Check | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed .` | clean |
| `flutter analyze` | No issues found |
| `flutter test` | 1,417 passed, 0 failed |
| `flutter build apk --release` | built at `d559b98` |
| Emulator scenes | 10 recordings, every run "All tests passed", 0 error lines |

## 8. Owner review checkpoint

Please review on a phone (the OPPO was out of scope here):

1. Victory at L268/L269 and a 5-device level at 360 dp.
2. Status bar icons on Home (light and dark), the map and gameplay.
3. Out of Moves at L140: Ohmi clear of the board; the recovery tiles.
4. Power Spin: feel of the 4.2 s run, ticks and the landing haptic.
5. Crates: Spark, Charge and Surge openings.
6. Store: confirmation, "not enough coins", purchase celebration.
7. Journey Claim All with many nodes.
8. Profile emblems and the rank bar.
9. Then decide on the art in `docs/PHASE18B_MISSING_ASSETS.md`.
