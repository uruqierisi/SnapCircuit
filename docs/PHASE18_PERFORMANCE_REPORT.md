# SNAP CIRCUIT — Phase 18 Performance Report

_2026-12-14. Branch `feature/phase-18-premium-quality`. No 60 FPS claim is
made: no frame timings were measured on hardware for Phase 18._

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

## 3. Hardware queue (OPPO A72, test id, `--keep-app-running`)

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

## 4. Evidence

- `build/evidence/phase18/release/` — release APK (debug-key signed).
- `build/evidence/phase18/device_emulator/` — Phase 18 on the emulator.
- `build/evidence/phase18/before_after/` — Phase 17 vs Phase 18.
- `build/evidence/phase18/after_logs/`, `video/tour_light.log` — the
  stalled runs, kept as evidence.
