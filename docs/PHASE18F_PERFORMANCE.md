# Phase 18F — Performance (brief §19)

**All numbers are from the Pixel 10 API 37 emulator** (`emulator-5554`,
x86_64, OpenGL ES through the host GPU, Impeller) on a Windows host, read
from the engine's own `FrameTiming`s (`SCENE frames` lines). They show
relative cost before and after 18F under identical conditions. They are
not phone frame rates: the emulator is far slower than a phone at
rasterising and its timings swing with host load. No OPPO A72 number from
earlier phases is reused here, and none was measured in 18F.

## 1. Engineering measures (PERF-001…005)

| Measure | Where | Requirement |
|---|---|---|
| Static board raster, tile caching, `SigStill`, cached backdrop, HUD repaint control, preloaded voices: unchanged | `sig_board_static.dart`, `sig_still.dart`, `sig_feedback.dart` | PERF-002 |
| Energy and device effects drawn from the existing per-frame board pass; no new layers, no `saveLayer`, no new blur (net diff of `MaskFilter.blur`/`saveLayer` since 37641f6: 0) | `sig_board_light.dart`, `sig_device_life*.dart` | PERF-003 |
| Living World: unpowered shading is a static painter repainting only when power changes; glows are radial gradients (no blur); the world image sits in its own repaint boundary; with nothing powered the animated painters do not tick | `island_shade.dart`, `island_power.dart`, `world_spots.dart`, `sig_island_scene.dart` (F-17) | PERF-003 |
| Ohmi beside the board keeps the same widget until its look changes (was rebuilt every frame) | `sig_gameplay_ohmi.dart` | PERF-003 |
| Automatic visual quality: sustained long frames drop ambient decoration only (F-19) | `visual_quality.dart`, `visual_quality_provider.dart` | PERF-004 |
| No frame-rate cap anywhere; reduced quality removes decoration, never approved feedback | — | PERF-005 |
| Particles are bounded (discharge ≤ 3 sparks, junction sparks per front step) and reuse the board pass | `sig_energy.dart` | PERF-003 |

## 2. Controlled A/B (PERF-006)

Before is the 37641f6 scene APK (`qa_compare18f_before.apk`); final is
the 7e4e791 scene APK (`qa_final18f_7e4e791.apk`). Same emulator, same
scenes, levels and taps, same capture (scrcpy, 1280 px). Before and
final alternate per scene, two rounds, on an idle host after a cold
boot. Nothing else ran on the host, and the Gradle daemon was stopped.

The emulator GPU failed once during the first attempt (KNOWN_ISSUES).
After a cold boot the runs went on from the failed one
(`build/phase18f/tools/perf_ab.sh` is resumable). Each before/final
pair therefore ran on the same boot. The data is in
`build/evidence/phase18f/performance/ab/`, and every run has 0 error
lines.

The figures are steady-state `FrameTiming`s, in ms (the first frames
after launch are excluded). "Frames" is the number of frames the
scene produced.

| Scene | Round | Build | Frames | build med | raster med / p90 | total med / p90 | frames > 16 ms |
|---|---|---|---|---|---|---|---|
| cmp_home_11 | 1 | before | 778 | 4.0 | 23.8 / 38.9 | 46.4 / 77.3 | 79 % |
| cmp_home_11 | 1 | final | 567 | 1.0 | 22.2 / 46.8 | 41.9 / 89.7 | 64 % |
| cmp_home_11 | 2 | before | 775 | 3.6 | 22.6 / 37.7 | 43.9 / 73.6 | 76 % |
| cmp_home_11 | 2 | final | 562 | 1.1 | 20.8 / 42.1 | 37.3 / 78.6 | 64 % |
| cmp_rotation | 1 | before | 1756 | 4.2 | 22.3 / 39.6 | 45.9 / 79.3 | 69 % |
| cmp_rotation | 1 | final | 1769 | 5.0 | 21.6 / 46.6 | 43.8 / 91.2 | 68 % |
| cmp_rotation | 2 | before | 1797 | 4.2 | 21.5 / 37.6 | 43.3 / 75.6 | 69 % |
| cmp_rotation | 2 | final | 1719 | 4.4 | 22.7 / 46.0 | 46.4 / 95.1 | 71 % |
| cmp_networks | 1 | before | 1540 | 3.8 | 18.6 / 35.4 | 32.6 / 68.2 | 59 % |
| cmp_networks | 1 | final | 1465 | 5.1 | 19.3 / 43.2 | 41.7 / 86.1 | 61 % |
| cmp_networks | 2 | before | 1426 | 4.5 | 22.0 / 43.9 | 45.5 / 88.4 | 70 % |
| cmp_networks | 2 | final | 1311 | 6.2 | 27.7 / 73.7 | 65.0 / 145.7 | 78 % |

| Scene | raster med before → final | total med before → final | total p90 before → final |
|---|---|---|---|
| cmp_home_11 | 23.2 → 21.5 | 45.1 → 39.6 | 75.4 → 84.2 |
| cmp_rotation | 21.9 → 22.1 | 44.6 → 45.1 | 77.4 → 93.2 |
| cmp_networks | 20.3 → 23.5 | 39.0 → 53.4 | 78.3 → 115.9 |

**Reading:**

- **Typical frames (medians):** unchanged. Rotation is 21.9 → 22.1 ms
  raster; Home is slightly cheaper on 18F (raster 23.2 → 21.5,
  total 45.1 → 39.6).
- **Slow frames (p90):** higher on 18F in every scene, by 9–16 ms
  total on Home and rotation, and by 38 ms on the three-network level.
  Round to round, the before build alone moves by 13 ms median on that
  scene (32.6 vs 45.5), so its size is uncertain. The direction is
  consistent, though: the peaks are the moments 18F made richer
  (travelling fronts, device power-up, junction sparks, multi-device
  waves). They are more work, by design.
- **Quality governor:** it switched to `reduced` once per final run on
  every scene (`VISUAL QUALITY reduced` in the logs). That is expected
  on this emulator, where most frames take over 25 ms (F-19).
  Feedback is never reduced, so the peaks remain.
- **Home frame count:** Home produces fewer frames in 18F (≈ 565 vs
  ≈ 775 over the same scripted scene). With the governor in `reduced`, the island
  animation stops, so fewer frames are needed.
- **Conclusion:** no regression in typical frames, and more cost in
  the peaks of the new feedback. Whether the peaks stay under 16.7 ms
  on a phone is unknown; it is item 7 of
  `docs/PHASE18F_DEVICE_CHECKLIST.md`. No phone frame rate is claimed.

## 3. Other runs

- **Footage runs:** `after_final/`, `showcase_final/` and
  `fresh_player_final/` carry their own `SCENE frames` lines
  (`*/performance/*.frames.txt`). Some were recorded while host work ran
  (analysis and tests), which inflated their frame times
  (KNOWN_ISSUES). They serve as footage only; none of their numbers is
  used for a performance claim.
- **The earlier `after/` set** (a851b89) against `before/` showed the
  Living World raster rise that F-17 fixed (Home raster median
  19.5 → 31.2 ms, then 23.6 after the fix). The controlled A/B above
  supersedes it.
