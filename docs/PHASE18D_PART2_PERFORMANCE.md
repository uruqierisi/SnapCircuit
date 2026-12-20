# Phase 18D Part 2 — Performance (physical OPPO A72)

_Closed 2026-12-20. Every number below was measured on the owner's OPPO
A72 (CPH2067, Snapdragon 665, Adreno 610, Android 11 / ColorOS 11.1,
1080×2400 at 60 Hz), serial `97dc1f89`. Automated runs used only the
isolated QA package `com.elevateurbox.snapcircuit.test` (profile builds,
`-P snapTestId=true`). Nothing was estimated, interpolated or derived by
inverting raster times._

## Method

- **Presented frames** come from SurfaceFlinger (`dumpsys SurfaceFlinger
  --timestats`) for the app layer, over exactly the scene window marked
  by the test's `SCENE` log lines: presented fps, present-to-present
  percentiles, frames on time (≤ 17 ms), one missed refresh (`missed1`),
  two or more missed refreshes ("long stalls", `missed2+`) and GPU
  latency (`post2acquire`).
- **CPU frame cost** comes from Flutter `FrameTiming` (build and raster,
  P50/P90/P95/P99; warm-up frames separated from steady state).
- **Memory:** `dumpsys meminfo` TOTAL PSS every 5 s. **Thermal:**
  `dumpsys thermalservice` skin/GPU/CPU before and after.
- From the part2c builds on, every run waited until the phone's skin
  temperature was below 31.5 °C, so builds are compared from the same
  thermal state. No screen recording ran during measurement.
- Tooling: `build/p2/oppo_measure.sh`, `sf_summary.py` (local, not in Git).
  Raw files: `build/evidence/phase18d_part2/oppo/performance/raw/<build>/`.

## Builds measured

| Tag | Code | What it adds |
|---|---|---|
| `18c2`, `18d` | 18C Part 2 and 18D (`cd169ed`) | baselines |
| `abl_none` | `cd169ed`, ablation build with nothing disabled | 18D baseline for victory and rapid play |
| `part2` | `be8af10`…`9820755` + full tile cache | Home grade bake (`c1e5d58`), board cache |
| `part2b` | partial tile cache | (only settled tiles cached) |
| `part2c` | + `SigStill` on HUD, tray, victory panel | first still-raster build |
| `part2d` | = `97b22dd` + `f9c6f13` | HUD and tray actually settle |
| `part2e` | = `36c510d` | backdrop baked; **the code of the installed release `02f9c95`** |

## Results

### Home, Dark Mode (idle with Ohmi)

| Build | fps | on time | long stalls |
|---|---|---|---|
| 18C2 r1 / r2 | 52.4 / 52.1 | 82 % | 0.3–0.4 % |
| 18D r1 / r2 | 52.1 / 51.7 | 81–82 % | 0.5 % |
| part2 | **60.0** | **97.1 %** | 0.4 % |
| part2c | 61.3 | 98.7 % | 0.2 % |
| part2d | 59.9 | 96.9 % | 0.4 % |

The 18D Home spent its GPU time on a full-screen `ColorFiltered` night
grade; ablation showed the grade alone cost 8 fps (52.0 → 60.3 with it
off). Baking the grade into the island art (`c1e5d58`) gives the same
picture at 60 fps.

### Resting Super Hard Victory (`victory_hold`, 15 s window)

| Build | fps | on time | GPU p50 |
|---|---|---|---|
| 18D (`abl_none`) | **28.3** | 0.0 % | 50 ms |
| part2 r1 / r2 / r3 | 32.8 / 32.8 / 32.6 | 15 % | 42 ms |
| part2b | 31.7 | 10 % | 42 ms |
| part2c r1 / r2 | 36.3 / 36.4 | 32 % | 36 ms |
| part2d r1 | 45.9 | 66 % | 26 ms |
| part2e r1 / r2 | **48.3 / 48.3** | **73 %** | 24 ms |

The owner's own 18D release on the same screen measured 25.0 fps
(`personal_18d_release_victory_superhard_idle_10s.timestats.txt`).
part2d r2 failed to start (the phone's screen had slept during the
cool-down wait; fixed in the script) and is not counted.

### Gameplay (scripted play, about 4.4 minutes, cool start)

| Build | fps | on time | long stalls | raster P50/P90/P99 |
|---|---|---|---|---|
| part2 (cool) | **43.6** | 71.4 % | **9.3 %** | 13.5 / 36.7 / 48.5 ms |
| part2c | 45.1 | 72.7 % | 6.0 % | 12.7 / 33.2 / 43.9 ms |
| part2d | 47.8 | 77.0 % | 3.6 % | 11.2 / 27.6 / 38.4 ms |
| part2e | **47.4** | 77.9 % | **3.6 %** | 10.7 / 26.9 / 37.6 ms |

part2 r1/r2 without cool-down measured 44.9 / 43.8 fps. The part2b
gameplay run (38.9 fps) started at 38 °C skin after back-to-back runs and
is **not comparable**; it is why the cool-down rule was introduced.
PSS during gameplay: 213–259 MB at start, 285–298 MB after 4.4 min
(no growth trend between builds). Skin temperature rose about 5–6 °C per
run in every build.

## Where the time went (ablations)

Ablation builds switched single layers off (never shipped):

- **Home:** night grade −8 fps; clouds, life, effects 1–4 fps each.
- **18D victory hold** (28.3 fps): board off 44.2, panel off 36.3, every
  other single layer ±2 fps. On top of the board cache: panel body,
  HUD, toolbar, board devices and backdrop each 3–5 fps.
- **Rapid play:** board off +10.8 fps, backdrop +3.7, tiles +3.0.

## Optimisations (kept)

1. Home night grade baked into the art (`c1e5d58`): Home 52 → 60 fps.
2. Board tiles and tray from a raster cache (`97b22dd`): victory 28.3 →
   32.8 fps. Host pixel comparison on levels 10/36/88, both themes: worst
   3/255.
3. `SigStill` for the HUD, booster tray and victory panel body, plus the
   fixes that let them settle (`f9c6f13`): victory 32.8 → 45.9 fps,
   gameplay 43.6 → 47.8 fps.
4. Backdrop gradient, traces and glow as one image (`36c510d`): victory
   45.9 → 48.3 fps; gameplay unchanged within noise. Host comparison:
   worst 1/255.

## Attempts that did not help or were not kept

- **Full tile cache** (re-rendered on every change): fine at rest, but a
  turning tile re-rendered the whole board image. Replaced by the
  partial cache (part2b), whose gain only showed once the HUD settled.
- **`SigStill` alone** (part2c): the HUD and tray never actually froze
  (fractional `Opacity` boundaries, clock-driven painters, a rebuilt
  `LayoutBuilder`); fixing those was worth more than `SigStill` itself.
- **Device rasters for lit board devices:** not attempted; they animate
  every frame.

## Not reached

60 fps on the resting Super Hard victory and in gameplay. The remaining
cost is the animated board (pulses, lit devices, sparks) and the victory
panel's animated effects, all approved visuals. The three-build matrix
(all scenes, 3 runs), Light Mode scenes, cold start and the 15–20 minute
session were not run: **DEFERRED BY OWNER** to a dedicated device session
(`PHASE18D_PART2_DEVICE_VALIDATION.md`).
