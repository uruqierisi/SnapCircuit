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
