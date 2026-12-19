# Phase 18C Part 2 — Performance (emulator profile build)

_2026-12-19. **Emulator measurements only**: they show relative change
against the Phase 18C baseline on the same emulator. They are not
evidence of 60 FPS on a physical phone; no physical device was used
(the OPPO was not touched)._

- Build: `flutter build apk --profile -P snapTestId=true
  -t integration_test/phase18_hardware_scenes_test.dart`
  (`build/qa_apk/qa_scenes18c2.apk`), at `fe60693` plus the scene script.
- Device: Android emulator Pixel 10 API 37, headless, `-gpu host`, on the
  Windows 11 dev host (16 GB; 1–3 GB free during runs).
- Method: unchanged from 18C. `FrameTiming` for the whole scene
  (`integration_test/support/frame_stats.dart`) and
  `dumpsys meminfo` TOTAL PSS at the scene's end.
- Raw files: `build/evidence/phase18c_part2/emulator/performance/`.

## Against the 18C baseline (dark theme)

Build and raster are median / P95 / P99 ms.

| Scene | 18C build | Part 2 build | 18C raster | Part 2 raster | 18C PSS | Part 2 PSS |
|---|---|---|---|---|---|---|
| Home idle | 4.1/13.9/28.0 | 6.0/16.0/26.2 | 29.6/62.9/122.7 | 27.4/54.4/95.3 | 154 MB | 155 MB |
| Spin | 3.7/12.8/21.9 | 4.4/14.6/25.1 | 22.6/48.3/91.3 | 23.7/53.5/78.1 | 159 MB | 153 MB |
| Crate | 6.0/18.0/29.7 | 6.6/23.0/32.2 | 27.4/48.7/77.8 | 28.6/58.5/96.0 | 157 MB | 151 MB |
| Store (incl. delivery) | 4.1/12.8/21.8 | 4.2/11.7/22.6 | 19.8/44.2/77.8 | 17.4/35.1/62.7 | 161 MB | 158 MB |
| Journey (pylon charge + burst) | 3.4/13.7/26.0 | 3.3/12.8/26.0 | 20.8/54.7/86.6 | 19.2/46.5/78.0 | 158 MB | 157 MB |
| Device lab (device + sector) | 5.6/16.3/29.0 | 6.1/18.3/30.3 | 27.9/51.9/74.5 | 24.2/48.1/78.0 | 152 MB | 156 MB |
| Victory Super Hard | 5.9/18.4/32.6 | 7.3/19.8/35.6 | 26.5/65.4/102.5 | 25.9/69.2/134.7 | 161 MB | 158 MB |

Reading: medians move by at most about 2 ms, and memory stays between
151 and 177 MB in every scene. Run-to-run variation on this emulator is
of the same size (for example, Super Hard light measured raster P99
101 ms against 134.7 ms dark). The full-resolution 384 px lab art and
the new layers add no measurable memory. Raster time is dominated by
the emulator's host-GPU translation, as in 18C.

## Part 2 scenes (both themes)

| Scene | Theme | Frames | Build | Raster | PSS |
|---|---|---|---|---|---|
| Out of Moves → +5 moves transfer | dark | 3972 | 6.0/13.7/21.4 | 17.3/31.2/47.3 | 163 MB |
| Out of Moves → +5 moves transfer | light | 3770 | 6.4/19.4/29.9 | 19.8/39.4/66.4 | 163 MB |
| Victory Normal | dark | 1378 | 4.9/12.1/22.6 | 20.9/46.5/92.0 | 156 MB |
| Victory Hard | dark | 1716 | 5.3/13.2/23.8 | 20.6/43.7/74.6 | 159 MB |
| World complete | dark | 2018 | 6.5/18.1/30.2 | 25.2/55.8/83.1 | 161 MB |
| Store | light | 2457 | 4.7/15.7/26.9 | 19.8/43.4/78.9 | 155 MB |
| Journey | light | 1398 | 3.4/15.4/28.9 | 18.4/47.3/94.6 | 157 MB |
| Showcase (Home, map, three wins) | dark | 6814 | 7.1/16.5/26.7 | 23.0/52.0/84.5 | 173 MB |
| Gameplay (4 min, levels 95+) | dark | 9812 | 7.4/17.2/28.2 | 20.0/54.2/74.9 | 177 MB |

`over16` counts (frames whose build or raster exceeded 16 ms) are in
the raw files; on this emulator they are dominated by raster time.

## Environment incidents

- Twice, after about 20 app launches, the emulator's host-GPU path
  failed: Impeller reported a maximum texture size of 0×0 and every
  launch aborted (`bad_alloc`, raster thread). A cold emulator restart
  fixed it both times. This is an emulator fault, not the app: the same
  APK ran every scene after the restart. The recording script now aborts
  a scene that has not started within 180 s instead of waiting.
- One background batch was stopped by Claude Code when host memory ran
  critically low; the remaining scenes were recorded one per run.
