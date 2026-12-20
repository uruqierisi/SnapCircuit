# Phase 18D — Final premium polish: report

_2026-12-20 · branch `feature/phase-18-premium-quality` · not pushed,
not merged; Phase 19 not started._

Companion documents: `PHASE18D_VISUAL_AUDIT.md` (per-section
verdicts), `PHASE18D_DEVICE_VALIDATION.md` (OPPO blocker, emulator
evidence, measurements), `PHASE18D_PERFORMANCE.md` (frame timings and
memory), `PHASE18D_ART_MANIFEST.md` (art changes and packages).

## Status at a glance

| Status | Items |
|---|---|
| **Implemented and verified on the emulator** | Sector Complete and World Complete full-screen sequences; rising device-chain notes; 3-2-1 countdown; Ohmi sleepy, encouraging, sway and double blink; six new sounds and softer ticks; restored ribbon tails; insufficient-coins sheet fix; Light Mode backdrop; map scene |
| **Verified (measured)** | store hold ≈1.46 s; +5 moves charged once; Journey regression case exact; Power Spin glyphs present in the release font |
| **Partially completed** | 28 of 30 scene recordings complete (two light captures partial); 18C2 vs 18D compared across boots, not as a controlled A/B; victory (ribbon only) |
| **Blocked** | everything on the OPPO (never connected); Ohmi's 12 new poses and 768 px islands (no reference-image generation; packages prepared) |
| **Untested** | physical audio and haptics, phone frame timing, the 15–20 min session, the final install on the phone |

## What changed (commits since Part 2, `4800e62`)

| Commit | Change |
|---|---|
| `d1bb0b8` | six original sounds: device chain, device chain high, low moves, last move, sector complete, world complete |
| `9abe566` | rising notes when one move lights several devices (≥ 90 ms apart, in flow order); a ring and soft cue at 3, 2, 1 moves left |
| `4ef9501` | full-screen Sector Complete (after the owner's sketch) and World Complete / Campaign Complete sequences |
| `afe517b` | Ohmi dozes on Home after 45 s, winks on Out of Moves until a heart is spent, sways and double-blinks |
| `aaf6ba8` | sector, insufficient-coins and rapid-turn recording scenes; the map scene targets the map |
| `f87067a` | the victory ribbons' clipped left tail restored (source-art defect) |
| `cc4de39` | snap and junction ticks softened; host renders load the real icon font |
| `44d8eae` | cooler Light Mode backdrop and a stronger board glow |
| `40e6fff` | coin confirmation sheets size to their content: the short-of-coins OK no longer sits under the gesture bar |
| `79b189b` | map scene drags toward earlier levels so the Back pill appears |
| `5aec1ec` | Ohmi pose and 768 px island regeneration packages |

Decisions: D-090, D-091.

## Tests and checks (run at `79b189b`, docs only after)

- `dart format --output=none --set-exit-if-changed .`: 598 files, 0
  changed.
- `flutter analyze`: no issues.
- `flutter test`: **1,529 passed, 0 failed** (Part 2: 1,464).
- New tests: device-chain cues and countdown
  (`sig_energy_chain_test.dart`); milestone scenes (26,
  `sig_milestone_scene_test.dart`); Ohmi moods; confirm sheet through
  its real route (33, `sig_confirm_sheet_route_test.dart`). Before the
  fix, the roomy-phone case failed with OK's bottom at 926.8 on a 923 dp
  screen.
- `dart run tool/generate_campaign.dart --check`: reproducible.
- Integration scenes (EMULATOR RUNTIME): every scene run that started
  passed, except the first map run, which failed on a scene-script bug
  (wrong drag direction, fixed in `79b189b`). Runs that never started
  (emulator GPU faults) are listed in the device validation doc.

## Unchanged

Economy, coin values, prices, reward quantities and odds, Power Spin
probabilities, levels, move limits, solutions, save format, progression
rules, purchases and monetisation. Since Part 2 the only change under
`lib/game/` is the board's cue sequencing (`board/sig_energy.dart`);
`economy/`, `levels/`, `save/`, `progression/`, `state/`, `boosters/`,
`assets/levels/`, `tool/campaign/` and `android/app/src` have no diff.
Application id `com.elevateurbox.snapcircuit`; label "Snap Circuit"
(the owner's uncommitted `build.gradle.kts` change, left unstaged).

## Release APK

`build/evidence/phase18d/snap_circuit_phase18d_5aec1ec_release.apk`
(67.2 MB). SHA-256
`547be6f8c68d91e4196a2b139c5dccd10b91921b616601dab95f93cbf7f1e950`.

- Package `com.elevateurbox.snapcircuit`, versionName 0.1.0 (code 1),
  targetSdk 36, label "Snap Circuit", not debuggable.
- Signed with the Android debug key (no production key exists or was
  created), APK Signature Scheme v2, verified. Same certificate as the
  18C2 APK (`afe24c4c…008f`), so it updates the phone without data loss.
- Permissions identical to 18C2 (INTERNET only).
- Contains the six new sounds, the repaired ribbons and the
  MaterialIcons glyphs.

**Not installed on the OPPO**: the phone was never connected. Steps are
in `PHASE18D_DEVICE_VALIDATION.md`.

## Evidence (`build/evidence/phase18d/`, gitignored)

| Folder | Content | Label |
|---|---|---|
| `emulator/video/` | 28 complete scene recordings (both themes) and 4 pre-fix captures | EMULATOR RUNTIME |
| `emulator/aborted/` | failed and partial captures, with the reason in the name | EMULATOR RUNTIME (not evidence) |
| `emulator/measure/` | store hold, +5 moves charge | EMULATOR RUNTIME |
| `emulator/screencap/` | adb screencaps after +5 moves | EMULATOR RUNTIME |
| `emulator/performance/` | frame timings, meminfo | EMULATOR RUNTIME |
| `emulator_ab/` | incomplete 18C2/18D A/B | EMULATOR RUNTIME |
| `host/` | milestone, Ohmi, spin and world renders | HOST TEST |
| `showcase/` | 114.7 s showcase, raw-audio and +34 dB copies, scene manifest | EMULATOR RUNTIME |
| `design-references/phase18d/` (in Git) | art regeneration packages | CONCEPT ART / references |

Raw recordings are untouched. The showcase's listening copy differs only
by +34 dB gain (stated in its file name and manifest).

## Remaining limitations

1. **No physical-device work**: baseline, performance, 15–20 min
   session, audio and haptics, the OPPO's screen and the final install.
2. Two light recordings (gameplay, failure_moves) are partial. The
   emulator's GPU path failed repeatedly; the dark versions are
   complete.
3. No controlled 18C2/18D A/B (the emulator crashed in both builds).
4. Ohmi's 12 poses and the 768 px islands need reference-image
   generation (§7.3, §10).
5. Reward stages stay dark in Light Mode (owner choice, D-091).
6. Victory, Energy Crate and Discovery Lab got no changes beyond the
   ribbon fix.
7. iOS untested (Windows host).

## Ready for owner acceptance?

**Not fully.** The 18D implementation is complete and verified on the
emulator and in host tests. Acceptance needs the OPPO run (baseline,
install, performance, sound and haptics), which could not be done.
