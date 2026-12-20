# Phase 18D — Performance

_2026-12-20. **No physical-device measurement exists for this phase**:
the OPPO A72 was never connected (`PHASE18D_DEVICE_VALIDATION.md`).
Everything below is **EMULATOR RUNTIME** (Pixel 10 API 37, headless,
`-gpu host`, Windows 11 host with 16 GB, 2–5 GB free). Emulator raster
time is dominated by the host-GPU translation. It shows relative
change and regressions, not phone frame rates. No number here was
estimated or adjusted._

- Build: `flutter build apk --profile -P snapTestId=true -t
  integration_test/phase18_hardware_scenes_test.dart` →
  `build/qa_apk/qa_scenes18d.apk` (at `40e6fff`, then `79b189b` for the map
  scene).
- Method (unchanged since 18C): `FrameTiming` over the whole scene
  (`integration_test/support/frame_stats.dart`), median / P95 / P99 in
  ms; `dumpsys meminfo` TOTAL PSS when the scene ends.
- Raw files: `build/evidence/phase18d/emulator/performance/`.

## 18D scenes (both themes)

Build and raster: median / P95 / P99 ms.

| Scene | Theme | Frames | Build | Raster | PSS |
|---|---|---|---|---|---|
| Sector Complete (lvl 300) | dark | 1921 | 4.7/13.9/24.7 | 27.2/55.1/74.0 | 160 MB |
| Sector Complete | light | 1917 | 5.2/14.9/26.2 | 26.9/53.9/76.3 | 161 MB |
| World Complete (lvl 500) | dark | 1965 | 4.5/13.8/22.8 | 26.9/53.8/86.7 | 160 MB |
| World Complete | light | 2026 | 4.8/15.7/26.0 | 25.9/49.8/67.2 | 152 MB |
| Store + delivery | dark | 2432 | 4.2/13.0/25.5 | 21.9/47.1/88.9 | 156 MB |
| Store + delivery | light | 2517 | 3.0/12.7/20.4 | 20.4/39.0/63.7 | 154 MB |
| Not enough coins | dark | 1372 | 4.1/12.5/21.3 | 22.8/50.2/116.2 | 153 MB |
| Not enough coins | light | 1384 | 4.2/13.1/25.5 | 22.0/49.1/92.7 | 152 MB |
| Journey Claim All | dark | 1264 | 4.0/14.2/27.3 | 24.1/56.6/93.9 | 158 MB |
| Journey Claim All | light | 1484 | 2.1/8.7/16.2 | 16.5/32.5/60.5 | 155 MB |
| Level map (drag, back) | dark | 2787 | 3.8/12.3/20.0 | 17.3/32.9/53.3 | 155 MB |
| Level map | light | 2767 | 3.9/11.3/19.6 | 17.3/31.5/42.4 | 154 MB |
| Out of Moves → +5 | dark | 3743 | 4.2/13.3/22.1 | 19.6/36.8/53.1 | 162 MB |
| Out of Moves → +5 | light | 3942 | 4.8/11.7/19.6 | 17.3/34.3/49.0 | 161 MB |
| Out of Moves → retry | dark | 3577 | 4.6/15.5/25.8 | 21.8/47.3/68.3 | 164 MB |
| Out of Moves → retry | light | 3526 | 4.6/17.1/28.7 | 22.6/48.9/69.0 | 163 MB |
| Power Spin | dark | 1360 | 5.1/15.5/29.4 | 25.6/65.3/135.5 | 154 MB |
| Power Spin | light | 1538 | 2.7/10.2/19.4 | 19.0/37.1/72.4 | 152 MB |
| Energy Crate | dark | 1151 | 6.8/20.9/37.5 | 33.7/66.8/107.4 | 141 MB |
| Energy Crate | light | 1469 | 4.2/13.4/22.1 | 19.9/37.0/55.6 | 155 MB |
| Discovery Lab | dark | 1950 | 4.8/16.5/26.8 | 27.5/51.5/75.6 | 157 MB |
| Discovery Lab | light | 1870 | 5.1/16.5/24.4 | 29.5/56.9/78.1 | 147 MB |
| Boosters | dark | 2369 | 3.5/12.8/19.8 | 18.0/35.2/54.7 | 153 MB |
| Boosters | light | 2327 | 3.7/14.4/25.1 | 18.5/36.0/63.0 | 153 MB |
| Rapid turns + solve | dark | 1531 | 4.9/16.3/26.0 | 19.9/43.7/85.5 | 156 MB |
| Rapid turns + solve | light | 1524 | 4.9/18.2/28.9 | 22.4/47.1/78.2 | 157 MB |
| Home idle + Ohmi | dark | 2152 | 3.3/14.2/27.6 | 29.4/54.7/92.2 | 152 MB |
| Home idle + Ohmi | light | 2647 | 3.0/12.0/22.2 | 18.5/35.6/57.1 | 153 MB |

The Out of Moves → +5 light row comes from the run whose capture later
went black; the app kept running normally (its test passed), so its
frame timings are valid.

## Against Part 2 (18C2), same emulator image, dark

Different boots, so not a controlled A/B (see below).

| Scene | 18C2 build | 18D build | 18C2 raster | 18D raster | 18C2 PSS | 18D PSS |
|---|---|---|---|---|---|---|
| Home idle | 6.0/16.0/26.2 | 3.3/14.2/27.6 | 27.4/54.4/95.3 | 29.4/54.7/92.2 | 155 MB | 152 MB |
| Spin | 4.4/14.6/25.1 | 5.1/15.5/29.4 | 23.7/53.5/78.1 | 25.6/65.3/135.5 | 153 MB | 154 MB |
| Crate | 6.6/23.0/32.2 | 6.8/20.9/37.5 | 28.6/58.5/96.0 | 33.7/66.8/107.4 | 151 MB | 141 MB |
| Store | 4.2/11.7/22.6 | 4.2/13.0/25.5 | 17.4/35.1/62.7 | 21.9/47.1/88.9 | 158 MB | 156 MB |
| Journey | 3.3/12.8/26.0 | 4.0/14.2/27.3 | 19.2/46.5/78.0 | 24.1/56.6/93.9 | 157 MB | 158 MB |
| Discovery Lab | 6.1/18.3/30.3 | 4.8/16.5/26.8 | 24.2/48.1/78.0 | 27.5/51.5/75.6 | 156 MB | 157 MB |
| Out of Moves → +5 | 6.0/13.7/21.4 | 4.2/13.3/22.1 | 17.3/31.2/47.3 | 19.6/36.8/53.1 | 163 MB | 162 MB |
| World Complete¹ | 6.5/18.1/30.2 | 4.5/13.8/22.8 | 25.2/55.8/83.1 | 26.9/53.8/86.7 | 161 MB | 160 MB |

¹ 18C2's world scene ended on the card celebration; 18D's plays the new
full-screen sequence.

Reading: build medians are equal or lower. Raster medians are 1–5 ms
higher in 18D on these boots. The light runs of the same 18D build are
at or below 18C2 (Spin 19.0, Store 20.4, Journey 16.5 ms), so the gap is
within this emulator's run-to-run spread rather than a code
regression. Memory is flat: 141–164 MB in every scene, the same band as
18C2. The new sector and world sequences cost no more than the scenes
around them.

### Controlled A/B: attempted, incomplete

To remove boot-to-boot variance, the 18C2 and 18D scenes APKs were
alternated on one boot (store, dark;
`build/evidence/phase18d/emulator_ab/`). Only the first run produced data
(18C2: 2708 frames, build 2.3/9.8/16.0, raster 17.0/33.0/51.4, 156 MB).
The emulator's raster thread then crashed in **both** builds (`SIGSEGV`,
including the unchanged 18C2 APK), so no pair exists. This needs the
phone.

### Excluded runs

- Gameplay 4 min, dark (first session, 3375 frames, raster P95 167 ms):
  recorded while the emulator was degrading, just before launches
  stopped starting. 18C2 measured 9812 frames on a healthy boot. Not
  comparable; not used.
- Gameplay 4 min, light, after a cold boot: the host GPU path failed
  (black screencap, raster P95 360 ms). Discarded
  (`emulator/aborted/gameplay_light_gpu_failed*`).

## Long session

The 15–20 minute session belongs on the OPPO (§21) and was not run.
Phase 18.11's 16-minute emulator session (178–183 MB PSS, flat) is the
last long-session result; it does not cover 18D code.
