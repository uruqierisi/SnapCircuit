# Phase 18 Final Emulator QA Report

Dates: 2026-12-17 to 2026-12-19. Branch `feature/phase-18-premium-quality`,
from `b08bacb`. Owner brief: "SNAP CIRCUIT — Phase 18 Final Emulator QA".
Evidence: `build/evidence/phase18_final_emulator_qa/` (gitignored).

## 1. Summary

- **The emulator QA ran in full.** There are 22 scenes, all driven by
  real taps on the Android Emulator (`emulator-5554`, Pixel 10 profile,
  Android 17 / API 37, 411 × 923 dp). Every value is checked against the
  save on disk. Final runs: **120 checks passed, 0 failed.** The OPPO
  was never addressed.
- **Three product defects were confirmed and fixed**, each with a
  regression test:
  1. **Victory stars covered the board's last row** on phones with a
     status bar and a bottom inset. The result lift read the insets
     inside the `SafeArea`, where they are zero. This is the overlap the
     owner asked about, and the earlier host renders could not show it
     (§3.3). Fixed in `a424e07`.
  2. **The last-life failure panel was wrong.** It said "Retry uses 1
     life · 0 of 5 left afterwards", but Retry then leads to Out of
     Lives. Fixed in `0776dcb`.
  3. **`NEXT DEVICE · ELECTRIC MO…`** was cut on 360 dp phones. Fixed in
     `76d8bb5` (§3.1).
- **The miniature board in earlier screenshots was a test-harness
  artifact**, not a game defect (§3.2). Approved board sizing during play
  is unchanged.
- **Two Low items are left for the owner** (§3.5):
  - Ohmi's antenna touches the board frame at the top of the hop.
  - A celebration interrupted by a kill does not show its remaining
    cards (by design, D-065).
- **Regression gate**, run in sequence:
  - format clean;
  - analyze clean;
  - **1,162 tests passed** (baseline 1,153);
  - release APK built at `99886e8`.
- **Emulator figures are not phone figures.** Memory plateaus at about
  178–183 MB PSS over a 16-minute session, with no growth after minute 5.
  Frame times are dominated by the emulator's GPU translation. No
  physical-device performance or haptic quality is claimed.

## 2. QA matrix

PASS = executed on the emulator and verified. Evidence:
`logs/<scene>_<theme>_qa.txt`, `screenshots/`, `recordings/`.

| Area | Check | Status | Evidence |
|---|---|---|---|
| Environment | Emulator only; OPPO never touched | PASS | every `adb` call uses `-s emulator-5554` |
| Environment | RAM/CPU checked before each run | PASS | 15.7 GB, 12 CPUs; 4.5–7.6 GB free before boot; `perf/host_memory.txt` |
| Environment | One emulator, scenes in sequence | PASS | `tool/qa/phase18_emulator_batch.sh` |
| Environment | Saves isolated from the owner's | PASS | test app id `…snapcircuit.test`, own profile per scene |
| Victory | Normal L267, Hard L268, Super Hard L269 won by real taps (Light and Dark) | PASS | 15/15 in each theme |
| Victory | Stars, actual moves, coins, devices | PASS | 12/15, 19/22, 22/24 moves; +40 coins each; all devices powered |
| Victory | Next Level, Replay | PASS | `win.L26x.next`, `win.replay` |
| Victory | Board size before, during, after | PASS (notes) | play 96–99 % of width; victory 82–94 % (§3.3) |
| Failure | Out of Moves, powered-device count | PASS | "0 of 5 devices powered" matches the analysis |
| Failure | Undo, Free Turn (25), +5 Moves (75) | PASS | −75 coins, budget 28 → 33; Free Turn turn costs no move |
| Failure | Retry costs exactly one life | PASS | 5 → 4 |
| Lives | Last life: Retry → Out of Lives at 0 | PASS | after fix `0776dcb` |
| Lives | Regeneration 3 minutes | PASS | life back after 181.2 s (180 s rule plus the screen's 1 s tick) |
| Lives | Heart-loss animation | PASS (visual) | recording 03; no separate assertion |
| Boosters | Undo, Hint, Hammer (targeting), Free Turn, Shuffle | PASS | free → owned → paid order checked for each |
| Boosters | Inventory, disabled/locked, unaffordable, saved | PASS | Shuffle locked before 15; 0 coins blocks Hint; save matches |
| Progression | Device unlocks (10, 30, 100) | PASS | Light and Dark at 30 |
| Progression | Sector unlocks; world unlock at 500 | PASS | NEW WORLD UNLOCKED at 500 |
| Progression | Milestones presented once (saved) | PASS | `unlock*.once` read the save from disk |
| Progression | Spark, charge ×2 and surge crates; balances; each opens once | PASS | +40; +40 + Hint; Undo + Free Turn; +120 + Hammer |
| Progression | Journey rewards claimed once | PASS | 26 rewards, 1500 → 1860, saved |
| Progression | Collection and Profile statistics | PASS | "10 / 30" devices; 278 stars, as in the save |
| Progression | Daily reward and Daily Challenge | PASS | claim 0 → 1; +60 coins, campaign untouched |
| Visual | Light and Dark | PASS | `screenshots/light`, `screenshots/dark` |
| Visual | Next-device truncation | **FIXED** | §3.1; Home shows `NEXT · CHARGING STATION · LEVEL 250` |
| Visual | Stars / mascot / board overlap | **FIXED** (stars), Low open (Ohmi) | §3.3 |
| Visual | Miniature board | DONE (test artifact) | §3.2 |
| Audio | Music on Home | PASS | real `LoopMusic` play logged |
| Audio | Rotation, connection, booster, victory, reward, failure sounds | PASS | started on the real SoundPool voices |
| Audio | Music and Sound switches independent | PASS | Music off pauses the loop; Sound off silences every effect; each works without the other |
| Settings | Reduced motion | PASS | victory panel still; setting survives a kill |
| Settings | Theme persistence | PASS | Dark set in Settings, reopens Dark after force-stop |
| Haptics | Physical feel | NOT CLAIMED | cannot be validated on an emulator |
| Stability | Force-stop and reopen | PASS | level, stars, coins, lives, hints, celebrations, attempt and moves, settings |
| Stability | Background and foreground | PASS | board and moves intact |
| Stability | Celebration interrupted by force-stop | PASS | no repeat, save intact (§3.5) |
| Stability | Rapid taps | PASS | 9 taps 40 ms apart → 9 moves, no exception |
| Stability | 16-minute session | PASS | 30 levels, no exception |
| Stability | Memory and frames | MEASURED (emulator only) | §4 |
| Evidence | Eight MP4 recordings | PASS | §5 |
| Regression | Format, analyze, full suite, release APK | PASS | §6 |

## 3. Investigations and defects

### 3.1 `NEXT DEVICE · ELECTRIC MO…` (confirmed, Medium, fixed `76d8bb5`)

- **Root cause.** The OPPO A72 runs at 360 dp. The Home journey card
  gives the line 236 dp. After " · LEVEL n" that leaves 167 dp, so 15 of
  31 device names were cut. Electric Motor needs 178 dp.
- **Fix.** When the whole line doesn't fit, the word DEVICE goes first:
  `NEXT · ELECTRIC MOTOR · LEVEL 750`. The level is never shortened.
- **Test.** Every device name at 236 dp; it fails 2 of 3 without the fix.
- **On the emulator:** Home shows `NEXT · CHARGING STATION · LEVEL 250`.
- **Before and after:** `screenshots/before|after/component_next_device_line_236dp.png`.

### 3.2 Miniature board in earlier screenshots (test artifact)

- **Root cause.** Host app tests set the drawing surface to the phone
  size, but `MediaQuery` still reported 800 × 600. The victory lift
  therefore shrank the board.
- **Fix.** In the test helper only (`1e6588e`). No game sizing changed.
- **On the emulator:** during play the board fills 96–99 % of the width,
  consistent with the OPPO recording (83–89 % at 360 dp).

### 3.3 Victory stars over the board (confirmed, Medium, fixed `a424e07`)

- **Symptom on the emulator.** At victory the board ended at 632 dp while
  the stars started at about 560 dp, so the last row sat under the stars
  in all three difficulties.
  - Before: `screenshots/before/emulator_victory_L267-269_light_stars_over_board.png`.
- **Root cause.** `SigPlayLayout` reads the insets through the
  `LayoutBuilder`'s `context`, which sits inside the `SafeArea`, where the
  system insets are zero. The lift therefore counted the status bar
  (52 dp) and the gesture bar (24 dp) as free room under the board.
- **Why the host QA missed it.** Host test windows have no system
  insets, so §3.3 of the first version of this report ("the stars never
  touch the board") was wrong for real phones.
- **Fix.** The insets are read outside the `SafeArea`. The lift is the
  identity matrix during play, so play-time board sizing is unchanged.
- **After.** The board ends at 554 dp, above the stars, in Light and
  Dark: `screenshots/after/emulator_victory_L267-269_{light,dark}_board_above_stars.png`.
  The board fills 88 / 94 / 82 % of the width at victory (L267 / L268 /
  L269).
- **Test.** `sig_result_lift_insets_test.dart`: victories at 80 and 95
  and Out of Moves, at 411 × 923 with 52/24 dp insets and at 360 × 800
  with 30/48 dp insets. All 6 cases fail without the fix (board bottom
  629 vs 561 allowed) and pass with it.
- **OPPO effect to confirm.** At 360 dp the victory board will be a
  little smaller than in the owner's recording, because it now clears the
  stars.

### 3.4 Last-life Retry copy (confirmed, Medium, fixed `0776dcb`)

- **Symptom.** With 1 life the Out of Moves panel said "Retry uses 1
  life · 0 of 5 left afterwards". But a level cannot start at 0 lives
  (GDD §8), so Retry spends the last life and opens Out of Lives.
- **Fix.** The panel now says "Retry uses your last life · then wait for
  a refill". No rule changed.
- **Test.** A host test plus the emulator `lives` scene: last life →
  Out of Lives → life back at 181 s → PLAY.

### 3.5 Owner decisions (Low)

- **Ohmi's hop.**
  - At the top of the hop, Ohmi's antenna touches the bottom-left of the
    board frame. The bounding box overlaps 18 dp; most of that is
    transparent pixels.
  - It never covers a tile or the stars.
  - Lowering Ohmi or shrinking the board would change the approved
    composition, so it is left as is.
  - Crop in recording 02.
- **Interrupted celebrations.**
  - Milestones are saved as presented before they show (D-065), so a
    kill mid-celebration never repeats a card and never loses a reward.
  - The emulator verified this: card 1 of 2 on screen, force-stop,
    relaunch, no repeat, save intact.
  - The cost: a card not yet seen is skipped. Here it was the second
    card, "Sector unlocked · Relay Yard".
  - Showing the remaining cards again would need a save-format change,
    so it is not changed.

### 3.6 Defects table

| # | Defect | Severity | Status |
|---|---|---|---|
| 1 | Victory stars over the board's last row (insets read inside the SafeArea) | Medium | Fixed, `a424e07` |
| 2 | Last-life failure panel promised a retry | Medium | Fixed, `0776dcb` |
| 3 | Next-device name cut on 360 dp phones | Medium | Fixed, `76d8bb5` |
| 4 | Host renders shrank the victory board (test harness) | Low (test only) | Fixed, `1e6588e` |
| 5 | Ohmi's antenna touches the board frame at the top of the hop | Low (cosmetic) | Open, owner decision |
| 6 | A killed celebration skips its unseen cards (D-065) | Low (design) | Open, owner decision |

**QA tooling faults found and fixed (no product impact):**
- lives timed on stale state;
- set compared by identity;
- Replay read a settled attempt;
- runner loops outlived their scene;
- a stale GPU-fault flag.

### 3.7 Emulator environment issues (not the app)

- **Emulator GPU fault.** Three times in about 50 runs, the app's raster thread
  aborted at start (`bad_alloc`, Impeller "maximum texture 0 × 0"). This
  was always before the first frame, matching the emulator raster crash
  not reproduced on the OPPO (Phase 18). The batch cold-boots and reruns
  the scene.
- **"System UI isn't responding".** This system dialog appeared on some
  boots and once covered five scenes' recordings. The checks passed
  regardless, because the tests drive Flutter directly. Those scenes were
  re-recorded on a clean boot, and the batch now refuses a boot with the
  dialog.
- **Screen off during the soak.** The emulator display timed out during
  the first soak recording. The screen is now kept on, and the soak was
  re-recorded.
- **Host sleep.** One rerun stalled when the PC slept. It was killed and
  rerun.
- **Host memory.** Free memory dipped to 596 MB once during a scene. The
  runner refuses to start a scene below 800 MB free.
- **First release build.** It failed once without a reproducible error.
  The immediate rebuild succeeded, and its checksum differs from the
  `c454c60` APK.

## 4. Memory and performance (emulator only)

These are emulator figures (x86_64 guest, host Intel UHD GPU). They are
**not** OPPO figures.

| Measure | Value |
|---|---|
| App memory (TOTAL PSS) per scene | max 141–168 MB |
| 16-min session | 101 MB at start → 177–183 MB from minute 5 to the end (max 188 MB); no growth trend |
| Session play | 30 levels won in 16 min, 0 exceptions |
| UI thread (build) per minute | p50 6.1–8.7 ms, p95 14.5–21.7 ms |
| Raster per minute | p50 18.8–24.1 ms, p95 39.4–61.1 ms, max 178 ms |
| Frames over 16.7 ms | 99–100 % (emulator GPU translation) |

The raster numbers mostly reflect the emulator's GPU path. Phone frame
timing still needs measuring on the OPPO (§8).

## 5. Recordings and screenshots

`recordings/` holds real screen recordings (720 × 1616) of the test
scenes, joined without re-encoding or editing.

| File | Scenes | Length |
|---|---|---|
| `01_home_navigation_and_collection.mp4` | nav (Light, Dark) | 4 min |
| `02_normal_hard_superhard_victory.mp4` | victories (Light, Dark) | 11 min |
| `03_failure_retry_and_lives.mp4` | failure (Light, Dark), lives | 7.5 min |
| `04_all_boosters.mp4` | boosters, boosters_locked | 2 min |
| `05_device_unlocks.mp4` | unlock10, unlock30 (Light, Dark) | 5 min |
| `06_sector_and_world_unlocks.mp4` | unlock100, unlock500, journey | 4.5 min |
| `07_energy_crates_and_daily_challenge.mp4` | crates, daily reward, daily challenge | 3.5 min |
| `08_persistence_theme_and_stability.mp4` | persist (force-stop), interrupted celebration, audio, 16-min session | 25 min |

- The Android launcher and splash appear between scenes (app start,
  background, relaunch).
- One frame of encoder noise starts the audio part of 08.
- Audio is not in the recordings: `screenrecord` captures video only.
  The audio checks come from the real players (§2).

Screenshots are full resolution (1080 × 2424). They are in
`screenshots/light` (26), `screenshots/dark` (9) and
`screenshots/before|after` (3 and 12).

## 6. Regression results

Run one after another, after the fixes, with the emulator off:

| Check | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed .` | clean (532 files) |
| `flutter analyze` | No issues found |
| `flutter test -j 2` | **1,162 passed, 0 failed** (3 min 31 s); baseline 1,153 |
| `flutter build apk --release` | built at `99886e8` |

No gameplay rule, level, difficulty, economy value, price, reward,
progression rule or save format changed.

## 7. Release APK and OPPO install

| Item | Value |
|---|---|
| File | `build/evidence/phase18_final_emulator_qa/release/snap_circuit_phase18_qa_99886e8_release_DEBUG-KEY-SIGNED_not-for-store.apk` |
| Commit | `99886e8` (`a675e62` and the docs commit change only tests, tools and docs) |
| Size | 62,804,959 bytes |
| SHA-256 | `018ff5681059892afd24ca24e22eb8a7b44751c4417cb6cac1f0123d3ad6dae7` |
| Signer | Android Debug (the owner's release key is not on this machine) |
| Package | `com.elevateurbox.snapcircuit`, versionName 0.1.0, targetSdk 36 |
| Permissions | INTERNET (plus the AndroidX receiver permission), unchanged |

Install on the OPPO by hand (owner's own action):

```bash
adb devices                                    # note the OPPO serial
adb -s <OPPO_SERIAL> install -r build/evidence/phase18_final_emulator_qa/release/snap_circuit_phase18_qa_99886e8_release_DEBUG-KEY-SIGNED_not-for-store.apk
```

`install -r` keeps the save. If Android refuses because of a different
signing key, do **not** uninstall: that deletes the save. Ask first.

To repeat the emulator QA, build the two test APKs with no emulator
running, then run `bash tool/qa/phase18_emulator_qa_all.sh`. Both steps
are in the script header.

## 8. Still required

- **Physical device (OPPO A72):**
  - the victory composition after `a424e07` at 360 dp (board above the
    stars, board share);
  - the next-device line and the last-life panel in the real app;
  - audio and haptics by ear and hand;
  - frame timing and memory over a long session.
- **Owner decisions:** §3.5 (Ohmi's hop, interrupted celebrations).
- **iOS:** not built or verified. It needs macOS with Xcode (SETUP §7).
- **Release signing** with the owner's key. This APK is debug-signed and
  not for the store.
- Not production-ready until the hardware checks and owner acceptance
  are done.

## 9. Changed files and commits

| Commit | Change |
|---|---|
| `76d8bb5` | fix: next-device line keeps the whole name on 360 dp phones |
| `1e6588e` | test: host app tests report the phone size to MediaQuery |
| `c454c60` | test: Phase 18 emulator QA suite and runner |
| `a16b08a` | docs: first version of this report (emulator blocked by memory) |
| `0776dcb` | fix: last-life failure panel says Retry leads to a wait |
| `a424e07` | fix: result lift keeps the board above the victory stars |
| `99886e8` | test: emulator QA covers audio, lives timing and recovery |
| `a675e62` | test: emulator QA force-stops the app mid-celebration |
| (this commit) | docs: final emulator QA results |

Product files changed:
- `lib/shared/signature/sig_next_device_line.dart`
- `lib/shared/signature/sig_failure.dart`
- `lib/shared/signature/sig_play_layout.dart`

Tests:
- `test/shared/signature/sig_next_device_line_test.dart`
- `test/features/gameplay/sig_failure_flow_test.dart`
- `test/features/gameplay/sig_result_lift_insets_test.dart` (new)
- `test/helpers/sig_app.dart`

QA suite:
- `integration_test/phase18_qa_*_test.dart`
- `integration_test/support/{qa_support,qa_audio,prod_support,scene_support}.dart`
- `tool/qa/phase18_emulator_{qa,qa_all,batch}.sh`

Docs:
- this report
- `docs/DECISIONS.md` (D-078)
- `docs/PROJECT_STATUS.md`
- `docs/AUTONOMOUS_DEVELOPMENT_PROGRESS.md`
