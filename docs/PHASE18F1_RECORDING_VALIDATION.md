# Phase 18F.1 — Recording validation (§5, §6, §21)

## 1. The corrupted Phase 18F fresh-player recording

`build/evidence/phase18f/…/fresh_session_dark.mp4` (785.3 s) was
presented in Phase 18F as valid gameplay evidence. It is not:

| Check | Result |
|---|---|
| Container | VFR (r_frame_rate 16000/1), 7,734 frames, 13 keyframes (~60 s apart), 1,772 duplicate DTS; no decoder errors |
| Frames | clean until ~62 s; from 63–64 s exactly black (mean 0.0), noise or torn; the I-frames at 82.6 s and 148.2 s are garbage too (not a broken reference chain) |
| Validator | **FAIL**: 659.4 s black, 60.7 s noise/partial, freezes up to 240 s |
| App during the take | rendered normally throughout: 27,097 frames with ordinary build/raster times, no `E/flutter`/FATAL in logcat, the captured audio has no gaps |

The 18F claims for this recording (REC-002, REC-007) were wrong and are
corrected in the 18F.1 report §B. A sweep of all 57 Phase 18F videos
found four more FAIL files (KNOWN_ISSUES K1-01); 51 are REVIEW (mostly
static stretches and DTS warnings), 1 PASS.

## 2. Root cause

Diagnosis runs on `emulator-5554` (Pixel 10 API 37, 1080 × 2424, host
GPU Intel UHD Graphics, emulator 37.1.11). Each run records the same
session three ways at once: scrcpy (guest software H.264 encoder on a
virtual display), the emulator's host-side `emu screenrecord` (WebM,
175 s segments) and periodic `adb screencap` PNGs of the guest's own
composed display. Reports: `build/evidence/phase18f1/validation/capture_diag*/`.

| Run | Renderer | Length | scrcpy | host screenrecord | guest screencap | Distinct fps (peak / median) |
|---|---|---|---|---|---|---|
| A | host GPU, guest Vulkan (Impeller Vulkan) | 9 min | FAIL from 4:39 (148 s black, 252 s corrupt) | 3 of 4 segments FAIL | corrupted after the run | 33 / 6 |
| B | SwiftShader (software) | 9 min | no black/corrupt frames | no black/corrupt frames | 30 / 30 clean | **5 / 1** (unusable) |
| C | host GPU, guest Vulkan off (Impeller GLES) | 12 min | FAIL from 10:50 | 2 of 5 segments FAIL (from ~8:15) | 3 of 44 black | 24 / 4 |

In run C the app sat on a static Out of Moves panel for ten minutes and
the capture still broke. Conclusions:

- The defect is **not in the game**: the app keeps rendering, and the
  corruption appears with no app activity.
- It is **not the video encoder**: three independent capture paths,
  including the guest's own framebuffer (screencap), break together.
- It is the emulator's **host-GPU rendering path** (gfxstream on the
  Intel UHD driver) degrading after a variable time (1–11 min).
  Software rendering is clean but too slow for real footage. The
  emulator offers no ANGLE/D3D backend in this build.

## 3. Reliable capture workflow

1. Cold-boot the emulator (`-no-snapshot-save -gpu host -feature -Vulkan`)
   before each take; GLES gave the latest onset.
2. Record with scrcpy at `--max-size=1280 --max-fps=60` (F-16), with
   audio, and keep logcat.
3. Validate every take immediately with
   `python tool/qa/validate_recording.py <take> --expect-audio --out <dir>`.
4. FAIL → discard and retake from a fresh boot. REVIEW → inspect the
   contact sheet and checkpoints by eye (the validator can miss smeared
   corruption, K1-03).
5. Deliver only validated takes; report the real distinct frame rate.
   Splices are never presented as one continuous take.

## 4. Phase 18F.1 deliverable recordings (§21)

All recordings come from the Android emulator. Nothing was recorded on a
phone. Inputs were automated legal taps. There was no frame interpolation,
and no take was spliced and presented as continuous. The capture rate is
variable: scrcpy sends a frame only when the screen changes. "Encoded fps"
is frames per second of video; "distinct peak" is the most distinct
screen updates seen in any one second.

### 4.1 Fresh-player gameplay

`build/evidence/phase18f1/fresh_player/SnapCircuit_18F1_fresh_gameplay.mp4`
(SHA-256 in `.sha256` beside it).

- **Build and profile:** QA session APK at 32fe484, fresh isolated profile
  (scene `fresh_rec`).
- **What it shows:** first launch, Home, PLAY, then levels 1–22. The player
  goes back to Home through Pause → MENU after levels 5, 12 and 20, and the
  take ends on Home at PLAY · LEVEL 23.
- **Length:** 13 min 40 s (820.5 s), one take.
- **Validator:** REVIEW. Every warning is a still stretch of 8–12 s, the
  pauses between levels.
  - 12,652 frames are classed ok; 0 black, noise or partial frames;
    0 decoder errors.
  - Audio is 820.4 s.
- **Rates:** encoded 15.4 fps average; distinct updates peak 16/s, median 3/s
  while active.
- **Checked by eye:** checkpoints at 00:05, 00:30, 01:00, 01:15, 02:00,
  03:00, 05:00, 07:00, 10:00, 12:00 and the last 10 s, plus the 48-tile
  contact sheet (`validation_final/`).

**Attempts:**

| Take | Build | Verdict | Note |
|---|---|---|---|
| 1 | 5fa1f02 | FAIL | Capture broke at 01:02 (625 s black, 94 s corrupted); the app kept running and the test passed. Kept in `failed_takes/take1/`. |
| 2 | 5fa1f02 | REVIEW | Valid, 13 min 22 s. Superseded by the G-33 fix; kept in `takes_5fa1f02/` (used for review pass 3). |
| 3 | 32fe484 | REVIEW | **Deliverable.** |

### 4.2 Before/after clips (§21.3)

**Builds:**
- BEFORE is the 18F build 51bf40d.
- AFTER is 18F.1 at 5fa1f02.
- The only difference between 5fa1f02 and the final 32fe484 is the victory
  meter fade (G-33).

**Scenes:**
- same seeded scenes on both sides;
- `integration_test/phase18f1_clips_test.dart`, `clips_batch.sh`;
- cold boot every three takes.

**Validation:**
- Every take was validated.
- A FAIL was retaken once from a fresh boot.

**Focused cuts:**
- The focused before/after cuts in `build/evidence/phase18f1/before/` and
  `after/` are trims of these takes. The source ranges are in
  `focused_manifest.txt`.
- They were re-encoded only to cut at exact times; no frames were added.

| Side | Recording | Verdict | Length | Encoded fps | Distinct peak | Bad frames |
|---|---|---|---|---|---|---|
| 18F 51bf40d | `clip_counter_light.failed1` | FAIL | 92.1 s | 9.9 | 8 | 0.0 s |
| 18F 51bf40d | `clip_counter_light` | FAIL | 218.3 s | 2.0 | 5 | 0.0 s |
| 18F 51bf40d | `clip_crate_dark` | REVIEW | 49.6 s | 10.7 | 10 | 0.0 s |
| 18F 51bf40d | `clip_overcharge_dark` | REVIEW | 88.3 s | 9.1 | 12 | 0.0 s |
| 18F 51bf40d | `clip_retry_dark` | REVIEW | 53.4 s | 8.8 | 7 | 0.0 s |
| 18F 51bf40d | `clip_victory_dark` | REVIEW | 78.1 s | 21.1 | 18 | 0.0 s |
| 18F 51bf40d | `sc_home_1_light` | REVIEW | 26.7 s | 9.6 | 5 | 0.0 s |
| 18F.1 5fa1f02 | `clip_counter_light` | REVIEW | 75.7 s | 20.9 | 17 | 0.0 s |
| 18F.1 5fa1f02 | `clip_crate_dark` | REVIEW | 37.8 s | 17.8 | 20 | 0.0 s |
| 18F.1 5fa1f02 | `clip_overcharge_dark` | REVIEW | 65.4 s | 19.6 | 19 | 0.0 s |
| 18F.1 5fa1f02 | `clip_retry_dark` | REVIEW | 38.0 s | 18.6 | 7 | 0.0 s |
| 18F.1 5fa1f02 | `clip_victory_dark` | REVIEW | 81.0 s | 20.3 | 15 | 0.0 s |
| 18F.1 5fa1f02 | `clip_victory_light` | REVIEW | 80.5 s | 18.3 | 13 | 0.0 s |
| 18F.1 5fa1f02 | `sc_home_101_dark` | REVIEW | 24.0 s | 23.1 | 2 | 0.0 s |
| 18F.1 5fa1f02 | `sc_home_11_dark` | REVIEW | 29.4 s | 17.2 | 4 | 0.0 s |
| 18F.1 5fa1f02 | `sc_home_1_light` | REVIEW | 24.5 s | 13.6 | 6 | 0.0 s |
| 18F.1 5fa1f02 | `sc_home_2_dark` | REVIEW | 23.2 s | 19.6 | 2 | 0.0 s |
| 18F.1 5fa1f02 | `sc_home_31_light` | REVIEW | 28.3 s | 12.9 | 7 | 0.0 s |
| 18F.1 5fa1f02 | `sc_level_190_dark` | REVIEW | 90.7 s | 21.1 | 18 | 0.0 s |
| 18F.1 5fa1f02 | `sc_level_420_light` | REVIEW | 91.2 s | 21.0 | 17 | 0.0 s |
| focused cut | `counter_consistency_18F1` | REVIEW | 50.1 s | 19.6 | 17 | 0.0 s |
| focused cut | `counter_consistency_18F` | PASS | 25.3 s | 8.3 | 8 | 0.0 s |
| focused cut | `energy_crate_18F1` | PASS | 31.1 s | 15.8 | 18 | 0.0 s |
| focused cut | `energy_crate_18F` | REVIEW | 41.2 s | 9.4 | 10 | 0.0 s |
| focused cut | `ohmi_placement_18F1` | REVIEW | 50.0 s | 18.6 | 14 | 0.0 s |
| focused cut | `ohmi_placement_18F` | REVIEW | 50.0 s | 19.5 | 18 | 0.0 s |
| focused cut | `overcharge_option_b_18F1` | PASS | 26.0 s | 18.4 | 19 | 0.0 s |
| focused cut | `overcharge_option_b_18F` | PASS | 26.0 s | 7.2 | 9 | 0.0 s |
| focused cut | `retry_lives_18F1` | PASS | 15.1 s | 16.5 | 5 | 0.0 s |
| focused cut | `retry_lives_18F` | REVIEW | 17.3 s | 7.8 | 5 | 0.0 s |
| focused cut | `victory_hierarchy_18F1` | PASS | 24.0 s | 19.1 | 15 | 0.0 s |
| focused cut | `victory_hierarchy_18F` | REVIEW | 24.1 s | 19.5 | 17 | 0.0 s |

**Notes:**
- `before/clip_counter_light` failed twice, on the stillness rule only.
  Neither take has black, noise or partial frames.
  - Take 1: a 34 s static victory screen, checked by eye.
  - Take 2: 129 s without a visual change from 01:00. Not inspected
    further and not used.
  - The focused 18F counter cut uses take 1, 20–45 s (PASS).
- `before/clip_victory_dark` was black three times before a valid fourth
  take. Each black take was discarded.

**Retry frame by frame:**
`clips/compare/retry_panel_frames_{before_51bf40d,after}.png` show every
captured frame around the heart crack.
- 18F: six hearts and "5 of 5 left afterwards" in two frames.
- 18F.1: five hearts and "4 of 5" in every frame.

### 4.3 Showcase and listening copy

`build/evidence/phase18f1/showcase/`. Hashes are in `showcase.sha256`.
The cut list is `build/phase18f1/tools/showcase_spec.json`.

**Content:**
- The segments are cut from validated takes.
- A 96 px caption band above the footage names each segment, "Emulator
  runtime · automated legal taps", and a BEFORE or AFTER tag.
- The opening card states the emulator, builds, input and audio.

**Format:**
- 576 × 1280 at a constant 30 fps. Frames are repeated only, never
  interpolated.
- Underlying distinct updates peak at 20/s.

| File | Length | Verdict | Bad frames | Loudness | Peak |
|---|---|---|---|---|---|
| `SnapCircuit_18F1_showcase.mp4` | 4 min 49 s | REVIEW (stills in title/segment pauses) | 0 | −21.1 LUFS (original game mix) | −1.2 dBFS |
| `SnapCircuit_18F1_showcase_listening_copy.mp4` | 4 min 52 s (includes its own "LISTENING COPY" card) | REVIEW | 0 | −16.3 LUFS (`loudnorm` −16 target) | −0.7 dBFS (one-pass `loudnorm` overshot its −1.5 dBTP target) |

**Segments:**
- fresh first launch;
- retry (before/after);
- victory level 52 (before/after);
- Overcharge Option B;
- level 190 Dark;
- level 420 Light;
- Home at levels 1, 11, 31 and 101;
- Energy Crate;
- level 52 in Light;
- closing card.

**Not in the showcase:**
- multi-device surge close-ups;
- device activation motion, unchanged in 18F.1 (DEV-001/002).
