# SNAP CIRCUIT — Phase 5 review: Flame board and core gameplay

_2026-12-12. For owner visual review before Phase 6. Every image and the video come
from the running app on the Android emulator (`emulator-5554`, Pixel 10 profile,
API 37, 1080 × 2424). Nothing is mocked or generated._

## 1. Evidence

Captured by `integration_test/visual_evidence_test.dart` and
`integration_test/gameplay_recording_test.dart` (`flutter drive`, see AGENTS.md).
Files are in `build/evidence/`, which is gitignored and not committed (D-015, D-045).
Re-create them with the commands in §6.

| # | File | Shows |
|---|---|---|
| 1 | `01_level1_light.png` | Level 1 (3×3), Light, tutorial caption |
| 2 | `02_level1_dark.png` | Level 1, Dark |
| 3 | `03_level10.png` | Level 10 (3×3, two devices) |
| 4 | `04_level20.png` | Level 20 (4×4, two locks) |
| 5 | `05_level50.png` | Level 50 (5×5, two sources, two channels) |
| 6 | `06_level75.png` | Level 75 (6×6) |
| 7 | `07_level100_7x7.png` | Level 100 (7×7, three sources, six devices) |
| 8 | `08_powered_circuit.png` | Level 20 one tap from solved: powered path, beads, lit battery |
| 9 | `09_unpowered_circuit.png` | Level 1 start: nothing powered |
| 10 | `10_locked_tile.png` | Level 16: padlocked tiles, "Locked tiles cannot rotate" |
| 11 | `11_multiple_sources.png` | Level 64 (6×6), Dark, two sources on two channels |
| 12 | `12_completed_level.png` | Level 12 solved by real taps: victory panel, 3 stars, +40 |
| 13 | `13_out_of_moves.png` | Level 3, Dark, budget spent: out-of-moves panel |
| — | `14_gameplay_recording.mp4` | **41.7 s** real play: levels 1→6 through the victory flow, then level 20 in Dark (locked-tile refusal, propagation, two devices, completion) |

## 2. Comparison with V5

| Area | V5 reference | Phase 5 | Assessment |
|---|---|---|---|
| Board size and position | ≈ 95 % width, directly under the HUD; terminals overlap the frame | 90 % width when no side terminals; shrinks (to ≈ 70–80 %) to keep side terminals on screen; vertically centred in the remaining area | **Differs.** Small boards leave a visible gap under the HUD (see O-1) |
| Light tiles | Tiles coloured **per circuit**; plain white conduits | Decorative saturated bodies (deterministic, no two neighbours alike); conduits are a navy ink band with a white core | **Deliberate change** to pass 3:1 on gold and green (U-4, D-044). Reads heavier than V5 |
| Dark tiles | Slate tiles, coloured rims, white conduits | Same structure; powered conduits use the channel colour with a white core and a soft glow | Close to V5 |
| Channel identity | Small shape in each tile corner (diamond, pentagon, triangle) | Shape badges on sources and devices; channel symbol on powered tiles' markers | Equivalent intent; V5 shows it on idle tiles too |
| Terminals and devices | Large (≈ 0.6 tile), sitting on the frame edge | 32–48 dp, outside the frame with a connector stub; original lamp, fan, robot, battery and source art | **Smaller than V5**, especially on 7×7 (O-2) |
| Power flow | Glow along the path | Fade staggered by flow depth after the rotation lands, travelling beads, device lights up last | Matches; beads are an addition |
| HUD | Logo, level, hearts, coins, devices, moves | Restart and theme buttons instead of logo and settings; same data and layout | Logo and settings wait for Phase 6 (D-029) |
| Tools bar | Five boosters, score | Not present | Phase 7 |
| Victory | Device icons, score, "Continue" | Stars, devices powered, coins, Next / Replay; finished board kept behind | Simpler; score and device row are Phase 6–7 |
| Out of moves | Red band panel, retry | Same structure, life cost stated | Matches |

## 3. Requirements check

| Requirement | Status |
|---|---|
| 100-level campaign playable through the Flame board, save and resume | ✅ app opens into the next level, resumes an attempt after relaunch (widget and device tests) |
| 3×3 → 7×7 responsive layout | ✅ `board_layout_test.dart` covers every campaign level |
| Smooth 90° clockwise rotation, snap, spring settle | ✅ easeOutBack quarter turns; undo animates back; reduced motion snaps |
| Rapid taps never duplicate or corrupt | ✅ 24/24 taps accepted on 7×7 on device; widget test checks logic/visual sync |
| Powered / unpowered, propagation, device activation | ✅ |
| Locked-tile feedback | ✅ shake, no move spent |
| Moves display, low-move warning | ✅ numeral and bar; ≤ 3 turns red |
| Win on final move, out of moves, retry, restart | ✅ widget tests; settlement exactly once |
| U-4 contrast, test un-skipped unchanged | ✅ plus stricter `board_style_test.dart` |
| Colour-independent channel identity | ✅ symbols plus semantics labels |
| Solver work off the UI thread; statuses preserved | ✅ unchanged (Phase 3); no solver runs during play |
| Stored solutions revalidated before use | ✅ `WitnessPlanner` (D-047), used by the device harness |
| 60 FPS | ⚠️ **Not verifiable on this emulator** (§4) |

## 4. Performance (emulator only)

`integration_test/performance_test.dart`, **profile build on the Android emulator**
(x86_64, host-GPU emulation), 2026-12-12. **No physical device was available**, so
none of these numbers is a phone measurement.

| Scenario | Frames | Build p50 / p90 / p99 (ms) | Raster p50 / p90 / p99 (ms) | Frames over 16.7 ms |
|---|---|---|---|---|
| Baseline: one spinner, no game | 223 | 1.2 / 2.2 / 4.3 | 14.9 / 18.7 / 22.3 | 27.8 % |
| Idle 7×7 (L100) with pulses | 233 | 1.2 / 3.3 / 8.7 | 14.3 / 18.9 / 25.0 | 27.0 % |
| Rapid taps on 7×7 (24 taps, overlapping rotations) | 300 | 1.7 / 5.5 / 10.8 | 14.5 / 18.5 / 23.4 | 21.7 % |
| 10 level transitions through victory (L1→L11) | 1305 | 1.5 / 4.8 / 10.6 | 14.5 / 18.9 / 25.8 | 25.0 % |

| Other | Result |
|---|---|
| Save (atomic write + backup, real file) | p50 15.0 ms, max 56.4 ms, off the frame path (write-behind) |
| Flush on background (hide/pause) | 3 ms; the attempt reloads identically after resume |
| Memory (RSS) | 212 MB at start → 255 MB after 7×7 → 260 MB after 10 transitions (peak 259–260 MB; it levels off, no growth across transitions) |
| Taps accepted | 24/24, no duplicates, all tiles land on their logical angle |

**Reading:** raster time on this emulator is the same with a lone spinner as with
the full 7×7 board, so the emulator's GPU emulation sets the floor; the game adds
little on top. Build (UI thread) stays far below budget. The tile raster cache
(D-046) cut idle build p50 from 2.1 to 1.2 ms and rapid-tap over-budget frames from
46 % to 22 % (before → after on the same emulator). **60 FPS must be confirmed on a
physical device** (O-5).

## 5. Outstanding visual issues (honest list)

| # | Issue | Proposal |
|---|---|---|
| O-1 | Small boards (3×3, 4×4) sit vertically centred, leaving a large empty band between the HUD and the board; V5 places the board right under the HUD | Phase 6 layout pass with the tools bar: anchor the board to the top of the play area, give spare height to the tools bar |
| O-2 | Terminals are smaller than V5 (≤ 48 dp); on 7×7 the device art is hard to read | Let terminals overlap the frame edge as in V5, raising the size cap |
| O-3 | Light-mode ink-band conduits read heavier and busier than V5's white lines | Inherent in the U-4 fix; could be refined (thinner band, per-circuit tile colouring) without dropping below 3:1 |
| O-4 | Victory panel covers most of the finished board; no device row or score | Phase 6 dialogs pass |
| O-5 | 60 FPS not demonstrated: emulator raster floor ≈ 15 ms even for an empty scene | Profile on a physical mid-range Android device |
| O-6 | Tile shake and lock refusal have no sound or haptics yet | Phase 9 (audio/haptics) |
| O-7 | Board semantics are an overlay of labels; screen-reader rotation uses the same tap path but was not tested with TalkBack | Phase 11 accessibility pass |

## 6. Reproduce

```bash
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/visual_evidence_test.dart -d emulator-5554
flutter drive --profile --driver=test_driver/integration_test.dart --target=integration_test/performance_test.dart -d emulator-5554
# recording: start the next command, wait for RECORDING_READY, then
#   adb shell screenrecord --time-limit 60 /sdcard/snap_gameplay.mp4
flutter drive --profile --driver=test_driver/integration_test.dart --target=integration_test/gameplay_recording_test.dart -d emulator-5554
```
