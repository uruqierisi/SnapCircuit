# Phase 18 Final Emulator QA Report

Date: 2026-12-17. Branch `feature/phase-18-premium-quality`, from
`b08bacb`. Owner brief: "SNAP CIRCUIT — Phase 18 Final Emulator QA".

## 1. Summary

- **Emulator gameplay QA: BLOCKED by host memory.** The only installed
  system image (Android 17, API 37) forces a 4 GB guest. With the editor,
  browser and messaging apps open, the host had 0.36 GB free (windowed)
  and 0.52 GB free (headless) after boot. Following the owner rule
  ("If memory becomes critically low, stop safely and report the
  blocker"), the emulator was shut down before any scene or recording ran.
  **No emulator test, recording or performance figure is claimed.**
- **The three investigations were completed on the host**, in renders
  that now report the real phone size:
  1. The truncated `NEXT DEVICE · ELECTRIC MO…` was a **real defect**
     on 360 dp phones such as the OPPO A72. It is fixed with a regression
     test (§3.1).
  2. The miniature victory board in earlier screenshots was a **test
     artifact**, not a game defect. The fix is in the test helper only
     (§3.2).
  3. Ohmi never covers a tile or the stars. At the top of its hop, its
     head can touch a device under the bottom-left of the board. This is
     **Low and cosmetic**, and it is left for the owner to decide (§3.3).
- A complete emulator QA suite now exists: 13 scenes with real taps,
  every number checked against the save, screenshot and lifecycle
  markers, recording and memory sampling. When about 6 GB of host RAM is
  free, it runs with one command (§5).
- Regression gate (run in sequence): format clean, analyze clean, **1,155
  tests passed** (baseline 1,153, plus 2 new), release APK built.

## 2. QA matrix

PASS = executed and verified in this pass. BLOCKED = not executed on the
emulator. "Host coverage" names automated host tests that exercise the
same rule; they are **not** emulator verification.

| Area | Check | Status | Host coverage / note |
|---|---|---|---|
| Environment | Emulator only; OPPO never touched | PASS | no `adb` command addressed any other device |
| Environment | RAM/CPU checked before start | PASS | 15.7 GB, 12 CPUs; log `perf/host_memory.txt` |
| Environment | One emulator, explicit serial | PASS | `emulator-5554` only |
| Environment | Memory critically low → stop safely | PASS (stopped) | 357 MB / 516 MB available; emulator shut down |
| Victory | Normal / Hard / Super Hard won by real play | BLOCKED | host: `sig_result_screens_test` plays 45, 80, 95 by real taps |
| Victory | Stars, actual moves, coins, devices | BLOCKED | host: moves 16/19, 28/31, 23/25 and all goals powered asserted |
| Victory | Next Level, Replay | BLOCKED | host: `sig_gameplay_screen_test` |
| Victory | Board size before, during, after | PARTIAL (host) | geometry at 360/393/411 dp, §3.2–3.3 |
| Failure | Out of moves, powered-device count | BLOCKED | host: "0 of 2 devices powered" vs analysis |
| Failure | Undo, Free Turn, +5 Moves (−75) | BLOCKED | host: `sig_boosters_play_test`, `ad_flow_test` |
| Failure | Retry costs exactly one life | BLOCKED | host: `sig_failure_flow_test` |
| Lives | Zero lives, regeneration (3 min), heart loss | BLOCKED | host: `player_state_test`, `player_controller_test` |
| Boosters | Hammer, Hint, Undo, Shuffle, Free Turn | BLOCKED | host: `sig_boosters_play_test`, `sig_failure_flow_test` |
| Boosters | Inventory, targeting, disabled, saved | BLOCKED | host: booster and save tests |
| Progression | Device, sector, world unlocks | BLOCKED | host: `sig_celebration_ohmi_test` (all 30 devices), `celebration_test` |
| Progression | Every crate tier, balances | BLOCKED | host: `sig_crate_sheet_test` |
| Progression | Milestone rewards only once | BLOCKED | host: `celebration_test` ("exactly once") |
| Progression | Collection and Profile statistics | BLOCKED | |
| Progression | Daily challenge | BLOCKED | host: `sig_daily_test` |
| Visual | Light and Dark | PARTIAL (host) | full-screen renders in both themes |
| Visual | Next-device truncation | **FIXED** | §3.1 |
| Visual | Stars / mascot / board overlap | DONE (finding) | §3.3 |
| Visual | Miniature board in renders | DONE (artifact) | §3.2 |
| Audio | Music, rotation, connect, win, fail, booster, reward sounds | BLOCKED | host: `music_test` (no audible check possible on host) |
| Audio | Independent music / SFX, reduced motion, theme persistence | BLOCKED | host: `preferences_controller_test`, `navigation_test` |
| Haptics | Physical feel | NOT CLAIMED | cannot be validated on an emulator |
| Stability | Force-stop and reopen, background / foreground | BLOCKED | host: save repository tests |
| Stability | Interrupted celebrations, rapid taps | BLOCKED | |
| Stability | 15–20 min session, memory, frames | BLOCKED | |
| Evidence | Eight MP4 recordings | BLOCKED | 0 of 8 recorded |
| Regression | Format, analyze, full suite, release APK | PASS | §4 |

## 3. Investigations and defects

### 3.1 `NEXT DEVICE · ELECTRIC MO…` (confirmed, Medium, fixed)

- **Root cause.** The OPPO A72 runs at 360 dp. The Home journey card
  gives the line 236 dp. After " · LEVEL n" that leaves 167 dp for
  "NEXT DEVICE · NAME", so **15 of 31 device names** were cut. Electric
  Motor needs 178 dp.
- **Why tests missed it.** The production campaign is longer than the
  host test fixture (100 levels), so the Electric Motor is "next" only on
  a real save. Host renders also used 393 dp.
- **Fix** (`76d8bb5`, `lib/shared/signature/sig_next_device_line.dart`).
  When the whole line doesn't fit, the word DEVICE goes first:
  `NEXT · ELECTRIC MOTOR · LEVEL 750`. Every name then fits at 360 dp.
  The level is still never shortened, and the screen-reader label still
  says "Next device …".
- **Regression test.** Every device name at the 360 dp width, plus the
  full label when it fits. It fails 2 of 3 without the fix.
- **Before and after:** `screenshots/before|after/component_next_device_line_236dp.png`.
  The "before" reproduces "ELECTRIC MO…" exactly.

### 3.2 Miniature board in earlier automated screenshots (test artifact, fixed in the test only)

- **Root cause.** `bootToGame` set the drawing surface to the phone size
  but left the test window at 800 × 600. `MediaQuery` therefore reported a
  600 dp tall screen. The victory lift measures the room under the board
  from `MediaQuery`, so it shrank the board to make room for the panel.
- **Production unaffected.** On a phone the window and `MediaQuery`
  agree, which matches the OPPO recording (83–89 % during play, about 75 %
  at victory).
- **Fix** (`1e6588e`, `test/helpers/sig_app.dart`). The test window now
  matches the phone size. Board sizing in the game was **not** changed.
- **Before and after:** `screenshots/before/host_victory_95_light_mq800x600.png`
  against `screenshots/after/victory_*`.
- **Board share at victory, host geometry** (frame plus device ring,
  screen width):

  | Phone | Normal L45 | Hard L80 | Super Hard L95 |
  |---|---|---|---|
  | 360 × 800 | 90 % | 83 % | 90 % |
  | 393 × 851 | 93 % | 87 % | 93 % |
  | 411 × 914 | 99 % | 96 % | 99 % |

  The owner's 75 % reading is probably the tile frame alone. These host
  figures include the devices around it.

### 3.3 Victory stars, Ohmi and the board (Low, cosmetic; owner decision)

Measured over two seconds of the victory animation (60 frames, covering
the whole hop) at the three sizes above:

- **The stars never touch the board.** The lift keeps the board 10 dp
  above the star band.
- **Ohmi never covers a tile:** 0 dp overlap with the board frame at
  every size and level.
- **Ohmi's head can reach the device band below the frame on the left**
  by 9–15 dp at 360 dp and up to 23 dp at 411 dp. The most is at the top
  of the Super Hard hop. When a device sits under the bottom-left corner,
  Ohmi touches its glow (frame sheet in
`screenshots/after/host_victory_ohmi_hop_frames_360.png`).

This was not reported from the physical recording. A fix would either
lower Ohmi or make the lift leave room for it, which shrinks the approved
board. Both change the approved composition, so it is left as an owner
decision and not changed.

### 3.4 Defects found

| # | Defect | Severity | Status |
|---|---|---|---|
| 1 | Next-device name cut on 360 dp phones | Medium | Fixed, `76d8bb5` |
| 2 | Host renders shrank the victory board (test harness) | Low (test only) | Fixed, `1e6588e` |
| 3 | Ohmi's hop can touch a bottom-left device | Low (cosmetic) | Open, owner decision |

## 4. Regression results

Run one after another, after the fixes:

| Check | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed .` | 0 changed (530 files) |
| `flutter analyze` | No issues found |
| `flutter test -j 2` | **1,155 passed, 0 failed** (3 min 29 s); baseline 1,153 |
| `flutter build apk --release` | built (59.9 MB) |

No gameplay rule, level, difficulty, economy value, price, reward,
progression rule or save format changed.

## 5. Running the emulator QA when memory allows

With about 6 GB of host RAM free before the emulator boots (close the
browser and messaging apps; the API 37 image needs a 4 GB guest):

```bash
flutter build apk --profile -P snapTestId=true -t integration_test/phase18_qa_play_test.dart
mkdir -p build/qa_apk && cp build/app/outputs/flutter-apk/app-profile.apk build/qa_apk/qa_play.apk
flutter build apk --profile -P snapTestId=true -t integration_test/phase18_qa_progress_test.dart
cp build/app/outputs/flutter-apk/app-profile.apk build/qa_apk/qa_progress.apk
(cd android && ./gradlew --stop)
flutter emulators --launch Pixel_10_API_37      # one emulator only
bash tool/qa/phase18_emulator_qa_all.sh
```

Per scene the runner:
- writes `logs/<scene>_<theme>_qa.txt` (QA PASS, FAIL and NOTE lines);
- saves full-resolution screenshots in `screenshots/<theme>/`;
- saves the recording in `recordings/raw/`;
- writes app and host memory samples to `perf/`.

The eight deliverable MP4s are then joined from the raw scene recordings:

| Recording | Scenes |
|---|---|
| 01 | nav |
| 02 | victories |
| 03 | failure, lives |
| 04 | boosters |
| 05 | devices |
| 06 | sectors |
| 07 | crates |
| 08 | persist_a, persist_b, audio, soak |

Until then, the earlier Phase 18 device evidence under
`build/evidence/phase18/` is the only on-device evidence.

## 6. Release APK

| Item | Value |
|---|---|
| File | `build/evidence/phase18_final_emulator_qa/release/snap_circuit_phase18_qa_c454c60_release_DEBUG-KEY-SIGNED_not-for-store.apk` |
| Commit | `c454c60` |
| Size | 62,804,959 bytes |
| SHA-256 | `e7c4458a84dcef6499172baf6151482d4ddc615c0c711e4f9fee30fb8cad68bf` |
| Signer | Android Debug (the owner's release key is not on this machine) |
| Package | `com.elevateurbox.snapcircuit`, versionName 0.1.0, targetSdk 36 |
| Permissions | INTERNET only (plus the AndroidX receiver permission), unchanged |

Install on the OPPO by hand (owner's own action):

```bash
adb devices                                    # note the OPPO serial
adb -s <OPPO_SERIAL> install -r build/evidence/phase18_final_emulator_qa/release/snap_circuit_phase18_qa_c454c60_release_DEBUG-KEY-SIGNED_not-for-store.apk
```

`install -r` keeps the existing save. If Android refuses because the
installed build was signed with a different key, do **not** uninstall
(that deletes the save). Install the previous build's key-matched APK
instead, or ask first.

## 7. Still required

- **This QA on the emulator:** all BLOCKED rows in §2 and the eight
  recordings, once the host has the memory (§5).
- **Physical device (OPPO A72):**
  - audio and haptics by ear and hand;
  - frame timing and memory over a long session;
  - the next-device line at 360 dp in the real app;
  - owner acceptance of §3.3.
- **iOS:** not built or verified. It needs macOS with Xcode (SETUP §7).
- **Release signing:** with the owner's key. This APK is debug-signed
  and not for the store.

## 8. Changed files

- `lib/shared/signature/sig_next_device_line.dart`
- `test/shared/signature/sig_next_device_line_test.dart`
- `test/helpers/sig_app.dart`
- `integration_test/phase18_qa_play_test.dart` (new)
- `integration_test/phase18_qa_progress_test.dart` (new)
- `integration_test/support/qa_support.dart` (new)
- `integration_test/support/prod_support.dart` (`reopen`, `release`)
- `integration_test/support/scene_support.dart` (run-time scene and theme)
- `tool/qa/phase18_emulator_qa.sh` (new)
- `tool/qa/phase18_emulator_qa_all.sh` (new)
- this report, `docs/DECISIONS.md` (D-078), `docs/PROJECT_STATUS.md`,
  `docs/AUTONOMOUS_DEVELOPMENT_PROGRESS.md`

Commits: `76d8bb5`, `1e6588e`, `c454c60`, then the docs commit.
