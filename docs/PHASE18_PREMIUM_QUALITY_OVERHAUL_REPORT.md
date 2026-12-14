# SNAP CIRCUIT — Phase 18 Premium Quality Overhaul Report

_2026-12-14. Branch `feature/phase-18-premium-quality` (from `e3c6c4f`).
Local commits only: nothing pushed, merged or published._

## 1. Summary

Phase 18 replaces the code-drawn, dashboard-like look with an illustrated
2.5D world ("Diorama Power Island", Study C), produced with Figma AI image
generation under the owner's approval (D-074) within the plan's included
credits. Interactive parts — tiles, current, sparks, glows, power states,
the mascot's eyes and all text — stay in code. Rules, campaign data,
levels 1–100, prices, rewards, odds and the economy are unchanged.

| Status | Item |
|---|---|
| Done | 18.1–18.8, branding check, accessibility fixes, docs, release APK |
| Done, emulator only | On-device captures of Home, map and devices (`build/evidence/phase18/device_emulator/`) |
| Pending hardware | 18.9 OPPO A72 QA, frame timings, memory, startup timing, full recordings |
| Owner decision | Final visual acceptance; P2 and the 15-level recommendation (`PHASE18_CAMPAIGN_RECOMMENDATIONS.md`) |

## 2. Delivered by subphase

| Subphase | What changed | Commit |
|---|---|---|
| 18.1 Art direction | Three studies, Study C chosen; style lock and pipeline (`tool/art/`) | `2bbe1a3` |
| 18.2 Living Home | Floating island with progression buildings, day/night grade, distant world island, Ohmi the robot (blinks, glances, points, cheers on tap); reduced motion shows one still frame; PLAY stays the dominant action | `31987d6` |
| 18.3 Devices | 31 illustrated devices; off is greyed, powered has colour, halo and pop, fault is red with an X tag — all drawn in code over the art; readable on 7×7; edge ports kept clear (`_artScale` 1.1) | `c642e75`, `e1c9d52` |
| 18.4 Gameplay feel | Phase 17 feel kept; devices now switch on visibly and boosters rock while armed; no fake connections (art reads `CircuitAnalysis` only) | `2cf4b63` |
| 18.5 Celebrations | Ohmi cheers on victory and worries on out of moves; device, world, landmark, event and campaign celebrations each show their own illustration; queue and save-before-show unchanged | `bfd28d2`, `de63983` |
| 18.6 Store and rewards | Illustrated boosters, crates, lives refill and daily gift; spin odds and prices untouched; no fake discounts or scarcity | `2cf4b63`, `12dfe27`, `9cd3ddc` |
| 18.7 Worlds and map | World island in the map header and the world picker with lock badges; campaign audit as recommendations only | `7330d9b`, `de63983` |
| 18.8 Sound | Optional original music loop with its own switch; music, sound and haptics independent; never blocks (D-075) | `2906452` |
| Accessibility | Tab bar, Looks banner and headings fit 320 × 640 at 1.3× and 1.6× text (pre-existing overflows) | `b261b44` |
| Code quality | Mascot timings as `SigMotion` tokens; victory parts split to stay under 400 lines | `dd7795f`, `db2d29f` |

## 3. Startup and branding

Verified on the emulator: the studio intro opens on the dark circuit
backdrop with the approved logo (no white flash before it), then Home.
Startup does not wait for the art: rasters decode in the background and
the code art covers the gap. The website attribution stays off Home.

## 4. Verification

| Check | Result |
|---|---|
| `dart format --set-exit-if-changed .` | clean (499 files) |
| `flutter analyze` | No issues found |
| `flutter test` | 1,098 passed |
| Preview renders (Light and Dark) | Home, devices, boards 3×3 and 7×7, store, album, map, events, spin, victory, failure, celebrations, large text: `build/evidence/phase18/` |
| Emulator, device captures | startup, Home, map, devices, release build Home |
| Emulator, longer runs | stalled or failed to render; see `PHASE18_PERFORMANCE_REPORT.md` §2 |
| OPPO A72 | not connected; nothing claimed |

## 5. Release candidate

`build/evidence/phase18/release/snap_circuit_phase18_DEBUG-KEY-SIGNED_not-for-store.apk`
(62.4 MB, SHA-256 `0a9336422d528722163fc20d07715762dae33efb54ecce908aabdc4131c21ec5`).
Built with the existing signing configuration; no upload key is present,
so it is signed with the Android debug key (`CN=Android Debug`). Not for
store upload. Application id unchanged.

## 6. Recordings

| # | Recording | Status |
|---|---|---|
| 3 (partial) | Home, map and devices, Light | `build/evidence/phase18/video/phase18_home_map_devices_light_50s.mp4`: emulator, 720 × 1616, variable frame rate (screenrecord writes frames on change), no audio track, real time |
| 1, 2, 4–9 | Showcase, gameplay, victory/failure/retry, unlocks, Light, Dark, startup, physical | Pending: the emulator stopped rendering; the tour (`integration_test/phase18_recording_test.dart`) is ready for the OPPO |

## 7. Open items

1. OPPO A72 QA (performance report §3), including the raster-thread crash
   seen once on a memory-starved emulator.
2. Owner visual acceptance of Phase 18.
3. More art if wanted: `PHASE18_ASSET_REQUIREMENTS.md`.
4. Campaign: the owner decides on the 15 easier late levels and P2.
