# Phase 18.11: Performance notes

_2026-12-16. **No hardware measurement and no emulator frame measurement
was made in this phase.** Nothing here claims 60 FPS on any device._

## 1. What could be measured

| Measure | Result | Where |
|---|---|---|
| Release APK size | 62,804,959 bytes (+423 KB against Phase 18) | host build |
| Full test suite | 1,139 tests in 3 min 17 s, 2 workers | host |
| New art decoded per screen | Map: ≤ 3 images at 288–300 px per visible checkpoint. Home: one extra 384 px rotor image | code |

## 2. Design choices for cost

- **Home:** the rotor, the lights and the clouds each sit in their own
  `RepaintBoundary`, so the static sky, island and buildings are not
  repainted per frame. The rotor is a single matrix transform of a cached
  image, with no per-frame decode or blur. Everything stops when the clock
  stops (reduced motion).
- **Map:** still one 100-level sector at a time, built lazily (10
  checkpoints, never 10,000 widgets). The decorations reuse three images
  decoded once at small sizes. The route haze is a plain wide stroke (no
  blur filter); the glows are radial gradients.
- **Victory:** aura arcs and embers are a single CustomPainter. The ribbon
  and star art are precached when the level opens.

## 3. Attempted emulator profiling

The plan was a profile build on the Pixel 10 API 37 emulator with
`dumpsys meminfo` sampled every 15 s during each recording
(`build/art18/emu_scene.sh`). Free host RAM fell to 0.8 GB during the
profile build with the emulator open, and the run was stopped for low
memory before any scene started (report §6). No numbers were recorded,
and none are estimated here.

## 4. Still to measure (hardware)

The list in `PHASE18_PERFORMANCE_REPORT.md` §3.4 still applies, plus:
- frame timing on the Home island (rotor, clouds, falls) in both themes;
- map scrolling across checkpoints with landmarks and a world gate;
- the Super Hard victory (arcs and embers) on a 7×7 board.
