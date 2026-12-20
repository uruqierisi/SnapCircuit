# Phase 18D — Device validation

_2026-12-20. Branch `feature/phase-18-premium-quality`._

## Physical OPPO A72: not connected (blocker)

The OPPO was authorised for this phase. It was not available at any
point in the session:

| Check | Result (checked about every hour, last at 05:15 CEST) |
|---|---|
| `adb devices -l` | no physical device (only `emulator-5554` while the emulator ran) |
| `adb mdns services` | nothing |
| Windows USB devices present | `VID_046D` (Logitech receiver), `VID_5986` (webcam), `VID_8087` (Intel); no OPPO vendor ID (`VID_22D9`) and no phone of any vendor |

So none of these was done: the §5 baseline (18C2 APK as a
data-preserving update, label and icon check, baseline recordings,
performance and memory), the §21 hardware comparison and the 15–20
minute session, physical audio and haptics (§20), the OPPO screen size
in §22, and the §26 final release install. Nothing was installed on,
uninstalled from or changed on the phone; its save is untouched. No
emulator result here is presented as a physical-device result.

**To finish on the phone** (in this order, by serial):

1. `adb devices -l` → note the serial and model; `adb -s <serial> shell
   dumpsys package com.elevateurbox.snapcircuit | grep -A3 signatures`
   and compare with `apksigner verify --print-certs` of the APK (both
   are the debug key so far).
2. `adb -s <serial> install -r build/evidence/phase18d/snap_circuit_phase18d_<commit>_release.apk`
   (`-r` keeps data; never uninstall, never `pm clear`). If the
   signatures differ, stop: do not uninstall.
3. Open the app, confirm the label "Snap Circuit", the icon and the
   player's level and coins are unchanged.
4. Performance and scenes on the phone: the isolated test package
   (`com.elevateurbox.snapcircuit.test`, D-057) with `flutter drive
   -P snapTestId=true --keep-app-running`, never the base package.

## Emulator runtime (Pixel 10 API 37, profile scenes APK)

Label: **EMULATOR RUNTIME**. Everything here ran on the Android emulator
on the Windows dev host, with the isolated test package and a fresh test
profile per scene, using `build/qa_apk/qa_scenes18d.apk` (profile
build of `integration_test/phase18_hardware_scenes_test.dart`).

Recordings (scrcpy, with the emulator's audio): 28 complete scenes in
`build/evidence/phase18d/emulator/video/`, plus the four pre-fix store
and not-enough-coins captures (`*_before_fix.mp4`). Every scene passed
its test, with no app error in logcat. Every video was scanned for black
or corrupt capture (a frame every 3 s) and the milestone, store,
journey, map and Out of Moves scenes were checked frame by frame.

| Scene | Dark | Light | What it shows |
|---|---|---|---|
| sector | ✓ | ✓ | level 300 → Super Hard victory → full-screen SECTOR 3 COMPLETE: modules power up, the gate locks, the next module opens, ENTER SECTOR 4 |
| world | ✓ | ✓ | level 500 → WORLD 1 COMPLETE: island lights, crest, next island glides in, ENTER WORLD 2 |
| store | ✓ | ✓ | Undo pack: confirm → delivery → PURCHASE SUCCESSFUL hold (measured, below) |
| insufficient | ✓ | ✓ | 20 coins, 40-coin pack → NOT ENOUGH COINS → OK (fixed this phase, below) |
| journey | ✓ | ✓ | the regression case, verified below |
| map | ✓ | ✓ | level 496: drag to 472, "↑ LEVEL 496" pill, back |
| gameplay | ✓ | partial² | four minutes of levels 95+ |
| failure_moves | ✓ | partial² | Out of Moves → +5 moves → charged once (below) |
| failure | ✓ | ✓ | Out of Moves → retry with a heart |
| spin | ✓ | ✓ | Power Spin generator |
| crate | ✓ | ✓ | Energy Crate charge bay |
| device_sector | ✓ | ✓ | Discovery Lab device and sector |
| boosters | ✓ | ✓ | the five boosters |
| rapid | ✓ | ✓ | four fast taps on one tile, then a solve |
| home | ✓ | ✓ | idle Home, Ohmi tapped twice |

### Measured on the recordings

- **Store hold** (`emulator/measure/store_hold.md`): PURCHASE SUCCESSFUL
  first visible at 53.90 s, run end ≈54.41 s, delivery closes 55.87 s:
  hold ≈1.46 s at 30 fps sampling (target 1.4 s); the title is on screen
  1.97 s.
- **+5 moves charged once** (`emulator/measure/out_of_moves_charge.md`):
  1500 coins at Out of Moves → 1425 after +5 MOVES (price 75) → 1425
  through the second Out of Moves to the end. adb screencaps taken
  independently of the recording confirm the app kept rendering.
- **Journey regression case**: 26 REWARDS CLAIMED, "Journey Rewards ·
  levels 10–260", +360 coins, ×1 Hammer, ×2 Hint, ×1 Undo, ×1 Free
  Turn, balance 1500 → 1860; the ribbon shows both tails.
- **Insufficient coins**: before the fix the OK button was half under
  the gesture bar (`*_before_fix.mp4`); after it, OK sits above it and
  returns to the store.

### Emulator incidents (environment, not the app)

- The host GPU path failed several times (as in 18C): the app's raster
  thread aborted (`bad_alloc`, later `SIGSEGV`) in both the 18D and the
  unchanged 18C2 APK, launches stopped starting, or the capture went
  black or striped while the test kept passing. Each time the emulator
  was cold-restarted. Failed captures are kept in
  `emulator/aborted/` with their reason in the name; none is used as
  evidence.
- ² The light `gameplay` and `failure_moves` captures went black part
  way through (capture fault; both tests passed). They are kept in
  `emulator/aborted/`. The pictures are valid up to 87 s (gameplay,
  several levels solved) and 65 s (failure_moves, through the Out of
  Moves panel in Light Mode). Re-recording failed twice more: the host
  GPU path broke after a cold boot, and a software-rendered
  (`-gpu swiftshader_indirect`) run was too slow to finish and was
  stopped (`emulator_swiftshader/`, partial, unused).
- One system ANR burst (`com.android.phone`) right after a boot made one
  run slow; it was re-recorded.

### Device sizes and text scale (host tests)

- Milestone scenes (`sig_milestone_scene_test.dart`): 320×568 at text
  scale 1.0 and 1.3, 390×844 at 1.3, 412×915 at 1.0 (the action button
  must be fully on screen), plus renders at 360×740.
- Confirm sheet through its real modal route
  (`sig_confirm_sheet_route_test.dart`): 320×568, 360×740, 390×844 and
  412×923, text scale 1.0 and 1.3, both themes, with a 24 dp gesture
  bar; OK / CANCEL must sit fully above it. The OPPO A72's own size (about 360×800 dp) is
covered by this range but was not run on the phone.
