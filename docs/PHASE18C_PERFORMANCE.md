# Phase 18C — Performance

_2026-12-19. **Emulator measurements only.** Nothing here claims 60 FPS or
any frame time on a physical phone. No physical device was used (the
OPPO was not touched)._

## 1. Method

- Build: `flutter build apk --profile -P snapTestId=true
  --target=integration_test/phase18_hardware_scenes_test.dart`.
- Device: Android emulator Pixel 10 API 37, headless, `-gpu host`, on the
  Windows 11 dev host (16 GB, about 3.5 GB free during runs).
- Frame timing: the engine's own `FrameTiming` (build and raster
  durations) collected for the whole scene by
  `integration_test/support/frame_stats.dart`, real-time (`fullyLive`).
- Memory: `dumpsys meminfo` of the test package right after each scene.
- Raw output: `build/evidence/phase18c/performance/*.frames.txt`,
  `*.meminfo.txt`.

## 2. Results (dark theme)

| Scene | Frames | Build ms med / P95 / P99 | Raster ms med / P95 / P99 | Frames > 16.7 ms | PSS |
|---|---|---|---|---|---|
| Home idle (baseline, unchanged in 18C) | 2144 | 4.1 / 13.9 / 28.0 | 29.6 / 62.9 / 122.7 | 1974 | 154 MB |
| Power Spin | 1449 | 3.7 / 12.8 / 21.9 | 22.6 / 48.3 / 91.3 | 1114 | 159 MB |
| Energy Crate (Charge) | 1266 | 6.0 / 18.0 / 29.7 | 27.4 / 48.7 / 77.8 | 1122 | 157 MB |
| Store + purchase delivery | 2512 | 4.1 / 12.8 / 21.8 | 19.8 / 44.2 / 77.8 | 1723 | 161 MB |
| Journey Claim All | 1346 | 3.4 / 13.7 / 26.0 | 20.8 / 54.7 / 86.6 | 924 | 158 MB |
| Device unlock (lab) + sector | 1946 | 5.6 / 16.3 / 29.0 | 27.9 / 51.9 / 74.5 | 1698 | 152 MB |
| Victory, Super Hard (L269) | 1600 | 5.9 / 18.4 / 32.6 | 26.5 / 65.4 / 102.5 | 1277 | 161 MB |

## 3. Reading

- The emulator's raster thread is slow everywhere: the unchanged Home idle
  scene already has a 29.6 ms median. Absolute numbers therefore say
  nothing about a phone. Relative to that baseline, every new 18C scene
  has an equal or lower raster median and P99.
- UI-thread build time stays low (median 3.4–6.0 ms); the new scenes add
  no expensive per-frame layout.
- Memory stays within 152–161 MB PSS across scenes; the new 1024×1536
  backdrops are decoded at width 1024 (`SceneBackdrop.image`).
- Zero `FATAL`, ANR or `E/flutter` lines in any run.

## 4. Still to measure on a physical phone

Frame timing and jank for every scene above, Surge crate specifically,
thermal behaviour over a long session, memory after 30 minutes, and
haptics. Requires the owner's authorisation to use a physical device.
