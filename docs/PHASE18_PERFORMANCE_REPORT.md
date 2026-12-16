# SNAP CIRCUIT — Phase 18 Performance Report

_2026-12-14, hardware results added 2026-12-16. Branch
`feature/phase-18-premium-quality`. No 60 FPS claim is made: frame
percentiles have not been measured on hardware yet (§3.4)._

## 1. What was measured

| Metric | Phase 17 (`e3c6c4f`) | Phase 18 | Change | Source |
|---|---|---|---|---|
| Release APK size | 59,410,230 B (56.7 MiB) | 62,382,202 B (59.5 MiB) | +2.97 MB (+5.0 %) | both APKs, `ls -l` |
| Bundled illustrated art | — | 91 WebP files, 2.7 MB | new | `assets/art/` |
| Bundled music | — | `lab_loop.ogg`, 345 KB | new | `assets/audio/music/` |
| Decoded canvas rasters (fixed sizes) | — | ≈ 13 MB (≈ 17 MB with mipmaps) | new | `art_rasters.dart` decode sizes |
| All art if every file were decoded at full size | — | 61.6 MB | upper bound, never reached at once | computed from file dimensions |
| Largest single image | — | island, 1024 × 1024 (4 MB decoded) | — | `assets/art/home/island.webp` |
| Unit and widget tests | 1,084 (Phase 17 close) | 1,098 | +14 | `flutter test` |

Canvas rasters are decoded once at a fixed size in the background during
the studio intro (never awaited, so startup does not wait for them); the
code-drawn art shows until they are ready. Widgets decode the mascot at a
fixed width so the precache and the widget share one cache entry.

## 2. What was not measured, and why

Frame percentiles, jank, memory and startup time need a stable device. The
OPPO A72 was not connected during Phase 18, and the emulator became
unreliable on this host during the QA session:

1. With little free host memory (1.1–4 GB of 15.7 GB), integration tests
   stalled after any sound effect played (both the Phase 17 baseline and
   Phase 18 builds; the Phase 17 baseline hung on the same device-detail
   step).
2. With the emulator restarted at 3 GB RAM, one Phase 18 release launch
   crashed in the Flutter raster thread (SIGSEGV in `memmove`) right after
   Impeller logged `Requested texture size (1, 1) exceeds maximum supported
   size of (0, 0)`, i.e. the emulator's GL context reported no texture
   capacity. Phase 17 did not crash in that boot.
3. After further restarts, both Phase 17 and Phase 18 drew only a black
   screen on every emulator configuration tried (host GPU, SwiftShader,
   3 GB and 4 GB), so no further comparison was possible.

Earlier the same evening, on the default 4 GB emulator, Phase 18 ran for
minutes through Home, map, devices, store, gameplay, pause and out of
moves without a crash (screenshots in `build/evidence/phase18/`).

**Open risk, first check on the OPPO A72:** item 2. If the raster crash
appears on hardware, reduce texture load first (decode the island at
768 px, raster sets at 160–192 px, lazy-load world and trophy sets on the
screens that use them) before considering any renderer change. No renderer
setting was changed.

## 3. Hardware results (OPPO A72, 2026-12-15)

OPPO A72 (CPH2067, Android 11, 1080 × 2400, 60 Hz), isolated test id
`com.elevateurbox.snapcircuit.test`. The owner's app and save were not
touched, and no phone setting was changed (ColorOS refuses the stay-awake
and screen-timeout settings over adb; the screen was kept on from the
laptop with key presses instead, see §3.5).

### 3.1 Startup (release APK, `am start -W`)

| Run | TotalTime |
|---|---|
| 1 (first launch after install) | 2,204 ms |
| 2–6 (cold, process killed) | 545, 536, 590, 556, 587 ms (median 556 ms) |

The 16 s recording shows the studio intro, the logo, then Home; no white
flash, no crash.

### 3.2 Memory (`dumpsys meminfo`, sampled every 20 s)

| Build | Scene | PSS avg / max | Graphics max | Native heap max |
|---|---|---|---|---|
| release | Home after cold start | 170 MB | 88 MB | 22 MB |
| profile | Home and Ohmi | 243 / 248 MB | 98 MB | 51 MB |
| profile | 5 min 47 s gameplay, levels 95–101 (7×7) | 260 / 269 MB | 102 MB | 53 MB |
| profile | victories (normal, hard, super hard) | 240–245 / 243–251 MB | 101 MB | 52 MB |
| profile | failure, heart loss, retry | 224 / 248 MB | 96 MB | 36 MB |
| profile | all five boosters | 243 / 250 MB | 99 MB | 46 MB |

Profile figures include the integration-test harness. Memory stayed flat
over the near six-minute run (no growth trend); graphics memory stayed
at about 100 MB in every scene.

### 3.3 Rendering stability: the emulator crash

No `Fatal signal`, `Impeller validation`, `FATAL EXCEPTION` or app ANR
appeared in any final run (logcat scan after each scene, 8 runs, about
14 minutes of recorded play). The emulator's raster crash followed an emulator GL
context that reported a (0, 0) maximum texture size; on hardware the
texture limit is normal and the same art never failed. **Conclusion:** an
emulator GPU fault, not an app defect. No renderer or texture change is
needed.

Two real issues were found and fixed on the phone:

1. **App fix:** a lifecycle event (e.g. pause) arriving while the app is
   being replaced in the tree made the music sync read providers from a
   deactivated element (`Looking up a deactivated widget's ancestor is
   unsafe`). `mounted` is still true then, so `SnapCircuitApp` now tracks
   `activate`/`deactivate`; regression test in `test/app/music_test.dart`.
2. **Test fixes:** the scene support wrote `settings.sound` as a bool
   while preferences are stored as strings (provider error); the victory
   scenes now launch once per run; celebration waits require the target to
   stay uncovered.

The ANRs seen during setup were all "Input dispatching timed out … does
not have a focused window", caused by the keep-awake key arriving while
the test activity relaunched, not by the app.

### 3.4 Still to measure on the OPPO

The phone disconnected during the Store scene and was not reconnected:

- Recordings 1, 7–14 (showcase, store, spin, crate, device, sector and
  world celebrations, Journey, Light/Dark tours).
- Frame timings and FPS, 7×7 board frames, rapid taps and audio stutter
  (`flutter drive --profile integration_test/phase5_5_perf_test.dart`,
  against `build/evidence/_archive_pre_phase18/phase17/perf_profile_continuation.txt`).

Video frame counts are not used as FPS: scrcpy only records frames that
change on screen.

### 3.5 How the recordings are made

`scrcpy` 5.0.1 records the screen on the laptop at full resolution, up to
60 fps, with device audio (Android 11 playback capture). Nothing is
installed permanently on the phone and no data is touched. The runner
(`build/art18/hw_scene.sh`) builds a profile test app, starts one scene,
records it in real time (no speed-up), samples memory and scans logcat.
While it runs, a laptop loop wakes the phone when asleep, dismisses the
swipe lock (the phone has no PIN) and sends a Shift press every 5 s,
pausing around app launch.

## 4. Original hardware queue

1. Cold start ×5 of the release APK: time to first frame and to Home; no
   white flash; no crash (watch for the raster crash in item 2).
2. `flutter drive --profile` `integration_test/phase5_5_perf_test.dart`
   against the Phase 17 numbers in
   `build/evidence/_archive_pre_phase18/phase17/perf_profile_continuation.txt`.
3. `phase5_5_screens_test`, `phase17_showcase_test`,
   `phase11_5_celebrations_test`, one at a time.
4. `phase18_recording_test` in Light and Dark (`--dart-define=TOUR=dark`)
   with `adb shell screenrecord`.
5. `dumpsys meminfo` on Home, Devices and a 7×7 board after 10 minutes.
6. Music, sound effects and haptics each on and off, independently.

## 5. Evidence

- `build/evidence/phase18/hardware/video/` — OPPO A72 recordings.
- `build/evidence/phase18/hardware/logs/` — drive logs, meminfo, crash scans.
- `build/evidence/phase18/hardware/startup_cold.txt` — cold-start timings.
- `build/evidence/phase18/release/` — release APK (debug-key signed).
- `build/evidence/phase18/device_emulator/` — Phase 18 on the emulator.
- `build/evidence/phase18/before_after/` — Phase 17 vs Phase 18.
- `build/evidence/phase18/after_logs/`, `video/tour_light.log` — the
  stalled runs, kept as evidence.
