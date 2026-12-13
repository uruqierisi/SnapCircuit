# Phase 5.5: Production Design Integration

_2026-12-13 · Branch `feature/phase-5.5-production-design` (from `main`) ·
Decision D-055 · Not merged, not pushed_

## 1. Summary

The owner approved the refined Concept D, "SNAP CIRCUIT Signature", as the
production visual direction. Phase 5.5 makes it the real app:
- `flutter run` now opens the Signature splash, then the main menu, map,
  device collection, settings and gameplay.
- Every number on screen comes from the real save: levels, stars, lives,
  coins and unlocks.
- There is one copy of the design. The production modules hold it, and the
  design lab renders those same modules with preview data.
- The engine is the single source of truth. Rendering reads `CircuitAnalysis`,
  and rewards and lives go through `PlayerController` exactly once.
- The Phase 5.1 board renderer and its screens were retired.

Owner decisions recorded (D-055):
- Keep the code-drawn device and map art.
- Keep the 17 synthesised sounds.
- No illustrator, no sound designer, no purchases.
- Physical Android and iOS testing are pending until hardware or macOS is
  available.
- Minor polish is allowed later; there will be no further major art
  iterations.

## 2. Git

| Commit | Content |
|---|---|
| `4f7fdf9` | chore: import the approved Concept D design lab from Phase 5.4 |
| `b978a9c` | refactor: extract the approved Concept D presentation into production modules |
| `e39782a` | feat: launch the production game in the approved Signature design |
| `cf7e45f` | fix: keep pause reachable over result panels and give every button its own tap action |
| `1a39955` | test: add Phase 5.5 device journey, screens, showcase and profile tests |
| branch head | docs: Phase 5.5 production integration report and decision D-055 (`git log -1`) |

Git safety:
- `main` is untouched.
- The design branches are preserved: `design/phase-5.2-concepts`,
  `design/phase-5.3-signature`, `design/phase-5.4-premium-refinement`.
- Their evidence in `build/evidence/phase5_{2,3,4}/` is kept.
- Nothing was pushed, merged or rewritten.
- No recordings, APKs, build outputs or secrets are committed.

## 3. What production contains (and what it does not)

| Area | Production behaviour |
|---|---|
| Splash | Logo (approved file, unmodified) and "Created by elevateurbox.com"; at least 1.8 s, then fades to the menu |
| Main menu | Real lives and coins. The hero board is Level 5's solved board once Level 5 is completed, otherwise Level 1's. PLAY · LEVEL n opens the saved attempt if there is one, otherwise the highest unlocked level. Sector progress, MAP, DEVICES, settings, attribution footer. The Phase 5.4 DAILY tile was removed: no daily feature exists yet |
| Map | 100 levels in 10 sectors with device milestones and real stars. Locked levels cannot be opened (tested). While an attempt is in progress, tapping a different level opens the saved attempt with a snackbar, so an attempt cannot be abandoned for free |
| Devices | A device is unlocked only after its milestone level is completed; the others show a silhouette and "UNLOCKS AT LV n". Detail view with off, powered and fault states |
| Settings | Sound effects, Haptics, Reduce motion, Theme (Light, Dark, System), all persisted. About shows the name, tagline and the attribution, which copies `https://elevateurbox.com` to the clipboard (no network or browser package). Licences |
| Gameplay | Real HUD (level, lives, coins, moves gauge, devices). Signature board, pulses only along engine-connected paths, result lift so panels never cover the board |
| Victory | Settled as soon as the board is solved, so a reward is granted exactly once even if the app is killed during the animation. NEXT LEVEL is available immediately. Tapping skips the sequence without duplicating anything |
| Failure | Out of moves shows the panel. RETRY settles the failed attempt (−1 life, once), plays the heart loss, then starts a fresh attempt |
| Pause | RESUME, RESTART, MENU. The text states the cost: "Restarting or leaving now uses 1 life" after a meaningful move, otherwise "…is free". Android back opens pause instead of leaving |
| Out of lives | Real countdown to the next life from `LivesState`; becomes "LIFE RESTORED" with a PLAY button when a life returns |
| Boosters | The five boosters are shown under "BOOSTERS · COMING IN A FUTURE UPDATE", each dimmed with a SOON lock badge. Tapping does nothing and consumes nothing (tested). The rules arrive in the owner's next phase |

Production never shows:
- concept selection or preview selectors;
- sample balances or mock rewards;
- lab toolbars, preview banners or dev shortcuts;
- fake buttons.

The lab (`lib/design_lab/main.dart`) is a separate entry point, used as an
internal tool. A test forbids it from reading player data or storage.

## 4. Architecture

- **`lib/game/board/`** holds the Signature Flame renderer (`SigBoardGame`,
  painters, device art, pulses, effects) behind a `BoardScene` interface.
  - Production uses `PuzzleScene`, which wraps the real `GameSession` and
    caches its analysis.
  - The lab uses `LabScene`.
- **`lib/shared/signature/`** holds the HUD, moves gauge, boosters, victory,
  failure, panels, result lift, press feedback and `SigPlayLayout`.
- **`lib/features/`**:
  - `menu/` (splash, home);
  - `progression/` (map, collection, device detail);
  - `settings/` (preferences, feedback, settings screen);
  - `gameplay/` (`SigGameplayScreen` with the flow and results mixins).
- **`lib/game/progression/`** gains three pure-Dart modules: `ProgressView`
  (a read-only view of the save), `DeviceRoster` and `CampaignSectors`.
- **`lib/services/audio/sig_feedback.dart`** provides `SigFeedbackLive`
  (flame_audio players, retrigger gaps, a six-voice cap, haptics) and
  `SigFeedbackSilent`.
  - The app overrides `feedbackOutputProvider`; tests default to silent.
  - Preferences are applied live.
  - The app lifecycle `hide`/`pause` stops all sounds.
- **Retired:**
  - the Phase 5.1 renderer (`CircuitBoardGame`, tile, terminal and frame
    components, `PowerView`, painters, `TileRaster`, tutorial guide);
  - `GameplayScreen` and its widgets;
  - `board_style.dart`;
  - their tests and five integration tests.
  `BoardLayout` and `channel_symbol` stay.
- **Unchanged:** the save format, `PlayerController`, `GameSession`, the
  economy, and the 100 levels. `generate_campaign --check` still matches.

## 5. Settings, audio and haptics

- The preference keys are `settings.sound`, `settings.haptics` and
  `settings.reduced_motion`, stored through `SettingsStorage`. A write failure
  keeps the in-memory value and logs with `debugPrint`.
- Audio uses the 17 bundled WAVs.
  - Per-sound retrigger gaps prevent duplicate playback, and at most six
    voices play at once.
  - With sound off, nothing plays.
  - Players drop `positionUpdater`, so they schedule no frame callbacks.
  - Everything stops when the gameplay screen closes or the app is
    hidden or paused (tested with a recording fake).
- Haptics go through `HapticFeedback`, and platform errors are caught.
  **Physical haptic quality is unverified**: the emulator has no vibration
  motor.
- Audio on the emulator was not judged by ear for this report. Recordings are
  silent (§9).

## 6. Accessibility and responsiveness

- Every button exposes its own semantics node with its label, `button` role
  and tap action. On device, Back had merged with the "SETTINGS" title; a
  regression test now covers it.
- Each booster has its own node, "not available yet".
- Reduced motion makes the rotation, the result lift and the victory
  sequence instant and removes pulses (tested).
- Layouts are tested at 360×640, 412×915, 600×1000 and 1000×700 with no
  overflow. Long button labels scale down instead of overflowing.
- TalkBack was not walked through by a person (backlog).

## 7. Tests and gates

| Gate | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed .` | ✅ 0 changed |
| `flutter analyze` | ✅ No issues found |
| `flutter test` | ✅ **645 passed** (Phase 5.4: 631), 0 skipped |
| Coverage (`flutter test --coverage`) | ✅ 96.0 % of lines overall (§7.1) |
| `flutter build apk --debug` | ✅ production entry point |
| `flutter build apk --debug -t lib/design_lab/main.dart` | ✅ lab entry point |
| `flutter run -d emulator-5554` | ✅ launches the splash, then the menu (`flutter_run_launch_*.png`) |
| Campaign | unchanged (`generate_campaign --check` byte-identical) |
| iOS | ⏳ not built: requires macOS |

New or rewritten unit and widget tests:
- `sig_gameplay_screen_test` (16): win settled once, NEXT, skip, retry −1
  life once, pause costs, back, rapid taps, pause after a win and over the
  failure panel.
- `sig_production_test` (11): boosters inert, sound stops with the screen,
  reduced motion, dark palette, four screen sizes, a11y actions, the hero
  rule, and an unsettled saved win settled once on launch.
- `app_smoke_test` (4) and `navigation_test` (5): map unlock gate, devices,
  settings persistence, back pauses, Back semantics.
- `preferences_controller_test` (7).
- `sig_board_render_test` (22): levels 1, 10, 16, 25, 36, 50, 64, 75, 88 and
  100 in both palettes.

Integration tests (emulator-5554, Pixel 10 API 37 image, x86_64, Android 17,
1080×2424 @ 2.625). Each one uses an **isolated profile**: prefixed
preferences (`it_phase5_5.`) and its own save directory, so the real save is
never touched.

| Test | Result |
|---|---|
| `phase5_5_journey_test` | ✅ the 18-step end-to-end journey (§8) |
| `phase5_5_screens_test` | ✅ 14 screens × light and dark |
| `phase5_5_showcase_test` | ✅ the 66 s showcase used for the recording |
| `phase5_5_perf_test` (`--profile`) | ✅ 9 scenarios plus an audio-off control (§10) |

### 7.1 Coverage

| Scope | Lines | Covered |
|---|---|---|
| All of `lib/` | 9,022 | **96.0 %** |
| `lib/game/circuit` (pure engine, target ≥ 90 %) | 366 | 100 % |
| `lib/game/board` (Signature renderer) | 1,533 | 97.8 % |
| `lib/features/gameplay` | 522 | 92.1 % |
| `lib/features` (all) | 1,351 | 93.9 % |
| `lib/shared/signature` | 1,303 | 99.6 % |
| `lib/services` | 111 | **73.0 %** |
| `lib/design_lab` | 2,651 | 93.1 % |

`lib/services` is below the 80 % target. `SigFeedbackLive`'s rules
(retrigger gaps, the voice cap, the sound and haptics switches) are
unit-tested with injected outputs (`signature_sound_test`). The uncovered
lines are its default outputs, which call the real audioplayers and
`HapticFeedback` plugins and cannot run under `flutter test`. They run on
device in the journey, showcase and perf tests. Backlog B-9.

## 8. End-to-end journey (production app, emulator)

`integration_test/phase5_5_journey_test.dart`, screenshots in
`build/evidence/phase5_5/journey/01…18`:

1. Splash.
2. Main menu.
3. PLAY opens level 1.
4. Win: coins +40 and unlock, exactly once.
5. NEXT LEVEL opens level 2.
6. Pause.
7. MENU (no move yet, so free).
8. Map with real progress.
9. Devices.
10. Settings: Dark.
11. Menu in dark.
12. Relaunch: progress, coins and theme persist.
13. Level 2 in dark.
14. Out of moves: no life lost yet.
15. RETRY: exactly −1 life, heart-loss animation.
16. Relaunch mid-attempt: the attempt resumes with its turns.
17. RESTART after a move: −1 life once.
18. Light again, relaunch: theme and lives persist.

## 9. Evidence (local, `build/evidence/phase5_5/`, gitignored)

| Item | Content |
|---|---|
| `screens/` | 28 screenshots (1080×2424): splash, menu, map, devices, device detail, settings, gameplay L45, pause, out of moves, victory sequence, victory final, out of lives, gameplay L100 and L64 (7×7), each in light and dark |
| `journey/` | 18 screenshots of the journey |
| `phase5_5_showcase.mp4` | **66.6 s**, 1080×2424 H.264, 642 frames (≈ 9.6 fps average). Map, two replayed levels, the current level, devices, the switch to dark mode, level 37. Real frames at the device's own pace |
| `phase5_5_journey_persistence.mp4` | **100.5 s**, 1080×2424, 117 frames. The journey including both relaunches. That test drives frames manually, so the video changes only when the test pumps: a sequence of states, not smooth motion |
| `performance_emulator_profile.json` | Raw profile timings |
| `flutter_run_launch_{splash,menu}.png` | `flutter run` launch check |
| `snapcircuit-production-debug.apk` | Production debug APK (not committed) |
| `*.log` | Drive logs |

**Recording limits:**
- `adb shell screenrecord` on the emulator writes a frame only when the screen
  changes, and the emulator encodes slowly. The frame rates above are
  **recording** rates; they say nothing about the app's frame rate.
- **No audio**: `screenrecord` cannot capture audio, so sound cannot be
  checked from the videos.
- One process ran at a time: no parallel emulators, recordings or test runs.

## 10. Performance (profile build, emulator only)

**Android emulator figures only (emulator-5554, x86_64, host GPU path), from a
profile build. No physical device was measured, and 60 fps is not claimed on
any device.** About 3 s of frames per idle case; actions as listed. The 5.4
bare-spinner baseline on the same emulator was raster 3.9 / 17.7 / 20.4 ms.

| Scenario | Frames | Build p50/p95/p99 ms | Raster p50/p95/p99 ms | Total p50/p95/p99 ms | > 16.7 ms |
|---|---|---|---|---|---|
| Menu idle | 332 | 1.2 / 2.7 / 6.3 | 15.3 / 19.9 / 22.5 | 22.7 / 28.5 / 37.3 | 27 % |
| Small board (L1) idle | 312 | 2.6 / 7.0 / 11.1 | 15.3 / 19.9 / 25.1 | 23.2 / 31.4 / 48.2 | 25 % |
| 7×7 board (L100) idle | 307 | 3.7 / 9.3 / 12.8 | 14.9 / 21.6 / 27.3 | 25.1 / 42.4 / 55.0 | 26 % |
| Multichannel (L41) idle | 326 | 3.1 / 6.4 / 8.4 | 14.7 / 19.1 / 22.3 | 23.6 / 28.4 / 43.8 | 23 % |
| Rapid taps, 7×7 (every 120 ms) | 187 | 4.9 / 11.0 / 14.4 | 17.0 / 44.4 / 56.0 | 30.5 / 87.0 / 107.1 | 53 % |
| Rapid taps, 7×7, **sound and haptics off** | 252 | 4.6 / 9.2 / 17.2 | 14.7 / 21.1 / 31.2 | 26.6 / 40.2 / 46.5 | 26 % |
| Victory (L1) | 291 | 4.3 / 9.6 / 12.6 | 14.5 / 21.7 / 31.7 | 25.4 / 40.8 / 48.2 | 26 % |
| Level transition (NEXT) | 170 | 2.8 / 6.9 / 11.8 | 13.9 / 21.3 / 23.4 | 22.6 / 41.8 / 62.3 | 21 % |
| Repeated retry (2 rounds, L2) | 542 | 3.8 / 9.9 / 15.8 | 15.0 / 31.6 / 51.6 | 25.8 / 62.1 / 84.9 | 35 % |
| Map scroll (6 flings) | 606 | 3.6 / 7.6 / 10.6 | 12.4 / 19.1 / 22.5 | 22.3 / 30.0 / 42.2 | 14 % |

"Total" is Flutter's `totalSpan`, which includes vsync queueing.

**Reading:**
- **Idle, menu, map, victory and transitions** match Phase 5.4 within about
  1 ms at p50. They sit on the emulator's ≈ 15 ms raster floor; build time is
  well under budget.
- **Rapid taps with sound on** are the outlier (raster p95 44 ms). The same
  taps with sound and haptics off drop to raster p95 21 ms, the level of the
  idle cases. The spikes therefore come from starting audio players on the
  emulator's software audio path, not from board rendering. Repeated retry
  (heart and failure sounds) shows the same pattern.
- **Next step:** measure both rapid-tap cases on a physical mid-range Android
  device first. If the spikes remain on hardware, the fix is a `SoundPool`
  low-latency path or preloaded players (backlog B-3).
- Two runs were made; the table is the second. The first run agreed within the
  run-to-run spread (for example rapid-tap raster p95 39.8 ms, then 44.4 ms).

## 11. Known limitations

- Physical Android and iOS are **not verified**: no frame rate, sound, haptics
  or TalkBack check on hardware.
- Audio spikes on rapid taps on the emulator (§10).
- Recordings are silent and recorded at a low, change-driven rate (§9).
- Boosters are visible but inactive until their rules phase.
- The art is code-drawn and the sounds synthesised, by owner decision.

## 12. Pre-release backlog

| # | Item | Owner / when |
|---|---|---|
| B-1 | Physical Android device: profile timings for §10's scenarios, sound balance, haptic feel, TalkBack walk-through | Owner hardware |
| B-2 | iOS build and run on macOS (`docs/SETUP.md` §7), including audio session behaviour | Owner macOS |
| B-3 | If B-1 confirms audio spikes: a low-latency sound path or preloaded players | After B-1 |
| B-4 | Booster rules, prices and the five tools wired to the economy | Owner's next phase |
| B-5 | Daily rewards and challenge (the DAILY menu tile returns with them) | Later phase |
| B-6 | Release build cold start (U-5) and release signing (no secrets in Git) | Release prep |
| B-7 | Minor visual polish only (owner: no further major art iterations) | Any time |
| B-8 | Trademark clearance (U-7), store material, privacy policy | Owner |
| B-9 | Raise `lib/services` coverage (73 %), for example with a fake plugin channel for the default audio and haptic outputs | Next phase |

## 13. Launch instructions

```bash
git checkout feature/phase-5.5-production-design
flutter pub get
flutter emulators --launch Pixel_10_API_37
flutter run                                  # the production app
flutter run -t lib/design_lab/main.dart      # internal design lab only
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/phase5_5_journey_test.dart   # end-to-end journey
flutter drive --profile --driver=test_driver/integration_test.dart \
  --target=integration_test/phase5_5_perf_test.dart      # profile timings
```

The integration tests use an isolated profile and never touch the real save.

## 14. Branch and commits

- Branch: `feature/phase-5.5-production-design`, from `main` at the Phase 5.1 tree.
- Commits are listed in §2. The docs commit is the branch head.
- **Not merged into `main`, not pushed. The next phase waits for owner approval.**
