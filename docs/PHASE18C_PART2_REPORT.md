# Phase 18C Part 2 — Completion, visual consistency and premium polish

_2026-12-19, branch `feature/phase-18-premium-quality`. All commits are
local. Nothing was pushed, merged or published. Phase 19 has not
started. Monetization, economy, odds, rewards, prices, levels and saves
are unchanged. The OPPO phone was not touched; all device evidence comes
from the Android emulator._

Evidence lives in `build/evidence/phase18c_part2/` (gitignored). Each
item below carries one label:

- **runtime (emulator):** seen in a profile build on the Pixel 10 API 37
  emulator.
- **host:** a widget-test render at real fonts and production art.
- **test-only:** an assertion with no image.
- **unverified physical:** not checked on a real phone.

## 1. What was implemented

| § | Item | Commit | Verified |
|---|---|---|---|
| 2 | Device audit: all 31 models (30 collectible plus the source) load production rasters. Contact sheet rendered from production art. Host tests now load `loadArtRasters()`, which was the root cause of the flat 18C host renders. | `0dde681` | host (contact sheet), test |
| 3 | Discovery Lab: full-resolution 384 px device art, reserved header/stage/panel regions, six sizes 320×568–430×932, text scale 1.0 and 1.3, safe areas, long names, light theme. Kind-specific motion: fan spin-up with air arcs, battery ring charge and breathe, robot stretch and hop, lamp ignite. | `0dde681` | host (16 renders), runtime (device_sector ×2) |
| 4 | Out of Moves: Ohmi sits inside the panel header (L140 clearance test kept). Retry: sad Ohmi and heart crack. +5 moves: an energy bolt climbs the gutter into the moves counter, which charges and shows "+5", with a cheering Ohmi. One charge only (test). | `5a57397` | host, runtime (failure, failure_moves ×2) |
| 5 | Journey Claim All: the pylon on its platform is the source. It charges base to top (1.0 s), bursts, then the staggered rewards and coin count-up play while Ohmi celebrates. Regression case unchanged: 26 rewards, 1500→1860 (+360), +1 Hammer, +2 Hints, +1 Undo, +1 Free Turn. | `6335183` | host (charge/burst/claim at 3 widths), runtime (journey ×2) |
| 6 | Store: Remove Ads is a full-width card with art, its price or OWNED, and RESTORE PURCHASES directly under it. Natural plurals ("3 Hints"). The redundant success snackbar is gone; screen readers still get an announcement. Confirmation sheet gains a spotlight and pedestal shadow. | `0a51231` | host, runtime (store ×2), test |
| 6 | Delivery: the machine stands on the workshop counter and the belt runs. Items land one by one, with counter 0→1→2→3 and one cue each. Ohmi goes operate → watch → celebrate. Skippable by tap and finishes once. Part 2 runtime fix: PURCHASE SUCCESSFUL now holds 1.4 s before returning by itself; it used to leave after about 0.7 s. | `0a51231`, `21a68b2` | runtime (frames 0→3 in `emulator/frames/`), test |
| 7 | Victory: CIRCUIT COMPLETE is centred between the HUD and the rising panel, so it never overlaps the panel or its stars (regression test at 320×568). Prestige fanfares: Normal keeps `victory`; Hard plays a gold brass fanfare; Super Hard plays a lightning crack and a violet arpeggio. The Super Hard plate carries the violet lightning crest. | `ff54701`, `ac1a278` | host, runtime (victory ×3 ×2), runtime audio |
| 8 | Milestones audited: checkpoint, sector, world, device, landmark and event cards already use the network, island and trophy art and Ohmi. The generated world trophy and sector gate were **not** bundled: they duplicated what those cards already show (no new systems). | `ac1a278` | host (`60_milestones/`), runtime (world, device_sector) |
| 9 | Ohmi expressions in code on the approved poses: new `surprised` (discover act). The existing set covers focused, thinking, sad, proud, starstruck and happy. | `fe60693` | host (lab ignite), test |
| 11 | Eleven original synthesised sounds (`tool/audio/generate_sfx_18c2.py`, RMS-normalised, peak ≤ 0.83): Hard and Super Hard victories, moves gain, delivery belt, pylon charge and burst, and lab switch, lamp, fan, generator and robot. All go through `SigFeedback`, so the Sound setting silences them. | `ff54701` | test, runtime audio (below) |
| 14 | `failure_moves` recording scene added. | `8f22701` | runtime |

## 2. Blocked or not done

- **§9 Ohmi pose artwork and §10 768 px world islands:** blocked. The
  available Figma `generate_image` takes a text prompt only, with no
  reference image, so it cannot reproduce Ohmi or the existing islands
  faithfully. No credits were spent on them, and no upscaled 384 px art
  is presented as new.
- **Physical-device verification:** none. Timings are emulator-only and
  make no 60 FPS claim for phones.
- **`map` scene:** recorded in both themes, but its final step fails.
  After the scripted drags the map had not scrolled, so "Back to level
  496" never appeared. This is the scene script (the drags hit a
  different `Scrollable`); the map itself renders correctly, and Part 2
  did not change it.
- **Host delivery mid-sequence captures** come out black before about 66 %
  of the run, a test-capture artifact. The emulator recording shows the
  full sequence (`emulator/frames/delivery_*.png`).
- **Insufficient funds / Play to earn** were verified in host tests
  (`sig_purchase_panel_test`, `insufficient_*` renders), not in a
  runtime recording.
- **Release-build glyphs:** the release APK was built and its label
  checked, but it was not run. The profile scenes APK uses the same
  bundled fonts, and its store recordings show the arrow, × and plural
  strings rendered correctly.

## 3. Audio evidence (runtime, emulator)

scrcpy captured the emulator's audio output. The capture sits about
30 dB below the source files, an emulator output level that did not
change with the device volume. The raw recordings
(`emulator/video/*.mp4`) are unedited.
`emulator/audio_gain/*_gain30dB.mp4` and the showcase apply one fixed
+30 dB gain with a limiter. The gain is labelled in each file name, and
nothing was cut, moved or replaced.

Cross-correlating each source WAV with the raw recordings (best
normalised match, time in seconds) gives:

| Recording | Best match | Other fanfares |
|---|---|---|
| victory_normal_dark | `victory` 0.95 @ 19.3 | hard 0.30, super 0.43 |
| victory_hard_dark | `victory_hard` 0.91 @ 27.8 | normal 0.15, super 0.22 |
| victory_super_hard_dark | `victory_super_hard` 0.91 @ 37.8 | normal 0.41, hard 0.28 |
| journey_dark | `pylon_charge` 0.82 @ 13.5, then `pylon_burst` 0.71 @ 14.5 | — |
| device_sector_dark | `lab_switch` 0.94 @ 22.7, then `lab_lamp` 0.89 @ 23.6 (a lamp device) | fan/robot/generator ≤ 0.29 |
| failure_moves_dark | `failure` 0.97 @ 27.0, `moves_gain` 0.66 @ 37.5 | — |
| store_dark | `reward_reveal` 0.85 @ 52.0, `delivery_belt` 0.47 @ 50.6 (quiet, under the reveals) | — |

Each prestige plays its own fanfare, once, at the victory frame
(checked against the video frame at 38 s for Super Hard).

## 4. Tests and analysis

- `flutter test`: **1,464 passed**, 0 failed (was 1,449 at 18C).
- `dart format --set-exit-if-changed .`: clean. `flutter analyze`: no
  issues.
- No test was weakened. Two store tests now also wait out the new
  1.4 s hold, and one asserts the delivery is still open (and readable)
  before the hold ends.

## 5. Performance

See `docs/PHASE18C_PART2_PERFORMANCE.md`. Against the 18C baseline on
the same emulator, medians moved by at most about 2 ms, within run-to-run
noise. PSS is 151–177 MB in every scene (it was 152–161 MB). This is
emulator only.

## 6. Credits and paid services

Figma AI image generation: **1 generation** in Part 2 (node `6:2`, the
milestone/store sheet). The Remove Ads art and the Super Hard crest come
from it; the world trophy and sector gate stay unbundled. No other
credits, purchases or paid services.

## 7. Commits (Part 2)

```
8f22701 test: failure_moves recording scene for the extra-moves transfer
21a68b2 fix: PURCHASE SUCCESSFUL holds before the delivery returns
fe60693 feat: Ohmi looks surprised as a device switches on in the lab
ac1a278 feat: Super Hard wins carry the violet lightning crest
ff54701 feat: prestige victory fanfares, plate above the panel, new cues
6335183 feat: Journey Claim All charges the pylon before the rewards burst out
0a51231 feat: workshop-counter delivery, Remove Ads card and store copy
5a57397 feat: Ohmi inside Out of Moves; recovered moves fly to the counter
0dde681 fix: Discovery Lab shows full-resolution device art in every layout
```

Plus the docs commit for this report. The owner's
`android/app/build.gradle.kts` change and the untracked
`design-references/` folders were never staged.

## 8. Release APK

`build/evidence/phase18c_part2/snap_circuit_phase18c2_8f22701_release.apk`

- `aapt` reports `application-label:'Snap Circuit'` and package
  `com.elevateurbox.snapcircuit`.
- Permissions are unchanged: only INTERNET.
- SHA-256 is in `release_sha256.txt`.
- It is debug-key signed, not for store submission.

## 9. Evidence (`build/evidence/phase18c_part2/`)

| Path | What | Label |
|---|---|---|
| `emulator/video/` | 32 recordings: 16 scenes × dark/light, raw audio | runtime |
| `emulator/audio_gain/` | 8 key recordings at +30 dB (labelled) | runtime, gain only |
| `emulator/frames/delivery_*` | Delivery 0→1→2→3 frames | runtime |
| `emulator/performance/` | Frame stats and meminfo per scene | runtime |
| `emulator/logs/` | Drive, scrcpy and error logs (0 error lines per scene) | runtime |
| `phase18c_part2_showcase_emulator_gain30dB.mp4` | 59 s trimmed showcase (lab, Out of Moves, store, Journey, three victories) | runtime, gain only |
| `showcase_parts/` | Its individual clips | runtime |
| `host/31_devices/production_contact_sheet.png` | All device rasters | host |
| `host/30_lab/` | Lab: 6 sizes, 4 kinds, light theme | host |
| `host/05_failure/`, `host/20_store/`, `host/40_journey/`, `host/50_victory/`, `host/60_milestones/` | Scene renders, both themes where captured | host |
| `before_after/` | 18C vs Part 2 host renders | host |
| `release_badging.txt`, `release_sha256.txt` | APK label and hash | build |

## 10. Files needed from the owner

- Image-referenced art, if wanted: Ohmi poses (surprised, sleeping,
  excited) and 768 px world islands need a generator that takes the
  approved art as a reference, or the original source files.
- A physical-phone review of the release APK (install by the owner).

## 11. Remaining acceptance criteria

- Physical 60 FPS and audio level on a phone: unverified.
- §9 pose artwork and §10 768 px worlds: blocked (see §2).
- `map` recording scene script: fix the drag target (does not block
  release).
