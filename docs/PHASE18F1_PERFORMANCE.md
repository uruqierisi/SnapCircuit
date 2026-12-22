# Phase 18F.1 — Performance and stability (brief §18)

**Every number here is from the Pixel 10 API 37 emulator**
(`emulator-5554`). The emulator is x86_64, renders OpenGL ES through the
Windows host GPU with Impeller, and runs profile builds. Numbers are read
from the engine's own `FrameTiming`s and the process RSS.

The emulator rasterises far more slowly than a phone, and its timings
swing with host load. These figures therefore compare runs with each other
and expose growth over time. They are **not phone frame rates**:
- no physical-device FPS was measured in 18F.1;
- no earlier OPPO A72 figure is reused.

## 1. Optimisation review

A read-only review covered the §18 list against the code at `88a7ce3`. It
found no disposal leaks: every `AnimationController`, ticker, timer and
subscription that was searched has a matching dispose or cancel. Findings
and outcomes:

| Item | Finding | Outcome |
|---|---|---|
| SigStill | The booster tray tag used `Opacity(0/1)`. A shown `Opacity` is a repaint boundary, so `SigStill` refused to snapshot the tray. This hit every booster-unlock level, notes, and armed Hammer or Free Turn. | **Fixed** (G-26). RED → GREEN at level 5 in `sig_still_gameplay_test`. |
| Hidden layers / frame scheduling | The crate and purchase-delivery cinematics are full-screen and opaque. They were pushed as translucent routes, so Home's island and Ohmi kept animating underneath for the whole scene. | **Fixed** (G-25): opaque routes. The fade is unchanged (tests). Celebrations stay translucent: their cards show the screen behind. |
| Living World | The 18F.1 planned-pad outlines were drawn in the animated painter. Once anything was powered, they were redrawn every tick. | **Fixed** (G-27): moved to the static shade layer. Pixel-identical at 0/5/10/30/100. |
| Static board cache, partial invalidation | OK (`sig_board_static.dart`, `sig_raster_cache.dart`). | — |
| Cached backdrops | OK. A trivial `traces()` list is rebuilt per frame. | Not changed. |
| HUD repaint isolation | Repaints are suppressed, but the HUD and tray widgets rebuild every frame while the board clock runs. | Not changed (KNOWN_ISSUES). Rebuilds are cheap next to raster; the fix touches the gameplay clock wiring. |
| Per-frame allocations | Home clouds and glows use live `MaskFilter.blur`. Victory recomputes event views per frame. There are small board-layer allocations. | Not changed (KNOWN_ISSUES). Pre-rendering the clouds is an art-sensitive change that needs phone profiling. |
| Particles | Bounded (≤ 3 discharges, pruned). | — |
| Device animations | Shutdown ends after 0.9 s. | — |
| Audio instances | One preloaded player per file, six-voice cap, one player per music layer. | — |
| Texture lifetime | Board caches are disposed. Two `ImageInfo` listeners and two cached `Picture`s are left to the finalizer. | Low; not changed. |
| Controller disposal | OK. | — |

No effect was removed or simplified to improve a measurement. There is no
frame-rate cap anywhere. The automatic visual quality fallback (F-19) is
unchanged: it only drops ambient decoration.

## 2. Extended stability session (PERF-002, PERF-003)

The scene is `integration_test/phase18f1_stability_scene.dart` (`stability`). It
ran on the scenes APK built at `4eca71a` (after the three fixes above),
on a cold-booted emulator with the dark theme. The log is
`build/evidence/phase18f1/session/logs/stability_dark.drive.log`.

The session ran **8 rounds and 18 minutes of active play**. Time spent in the
background is excluded from the active clock. Each round:

1. Home → PLAY.
2. Two consecutive victories, dismissing any milestone celebration.
3. Undo (free allowance) and Hint on a fresh board. Hint was taken from
   stock while it lasted (6 → 0), then bought with coins.
4. An honest loss and RETRY on odd rounds (4 retries).
5. Pause → MENU → Home.
6. Store, then a scroll.
7. Power Spin: spun and collected in round 1, opened and closed after that.
8. A theme switch, alternating light and dark.
9. Sound and music muted, then restored.
10. HOME for 4 s and back, driven by the host on the real Android
    lifecycle; 8 background/resume cycles.

The result is 6/6 checks PASS, with no error lines.

| Round | Active at start | Frames | Build P50/P90/P99 ms | Raster P50/P90/P99 ms | RSS | Image cache |
|---|---|---|---|---|---|---|
| 1 | 0 s | 7478 | 3.9 / 8.4 / 21.6 | 15.6 / 29.3 / 69.2 | 306 MB | 45 images, 54 MB |
| 2 | 188 s | 4813 | 3.4 / 7.3 / 19.6 | 14.4 / 24.8 / 57.3 | 314 MB | 38, 35 MB |
| 3 | 299 s | 6423 | 3.9 / 7.9 / 20.6 | 14.8 / 25.6 / 62.8 | 318 MB | 41, 35 MB |
| 4 | 448 s | 4905 | 3.6 / 7.6 / 20.8 | 14.6 / 25.0 / 57.1 | 319 MB | 38, 35 MB |
| 5 | 563 s | 5699 | 3.7 / 7.7 / 16.1 | 14.5 / 25.0 / 59.6 | 318 MB | 41, 35 MB |
| 6 | 694 s | 6178 | 3.9 / 8.3 / 21.7 | 15.1 / 28.4 / 58.0 | 320 MB | 41, 42 MB |
| 7 | 842 s | 6001 | 3.8 / 7.8 / 16.2 | 14.6 / 24.7 / 57.0 | 323 MB | 41, 35 MB |
| 8 | 979 s | 4891 | 3.7 / 7.8 / 19.0 | 14.7 / 25.4 / 54.4 | 322 MB | 38, 35 MB |

**Reading it**

- **Memory:** after the first round, which warms shaders, images and caches,
  RSS settles at 314–323 MB. Growth from round 2 to round 8 is **+2.5 %**
  (the check allows 25 %). There is no climb across eight background/resume
  cycles, four theme switches and four retries.
- **Image cache:** it stays at 38–45 entries and about 35 MB, with 5 live
  images. Round 6's 42 MB is the Power Spin art, released again by round 7.
  The cache does not grow with play.
- **Frame cost:** build and raster medians are flat from round 2 to round 8
  (build about 3.7 ms, raster about 14.6 ms). Nothing degrades with session
  length.

The raster times are the emulator's. On a phone the GPU does this work, and
these numbers say nothing about a phone's frame rate.

**Recording.** The session's screen recording failed the validator: it was
black from 00:39, and the capture path broke on that boot. During the same
minutes the app's own frame timings stayed flat and every check passed. The
black video is therefore a capture fault, not a rendering one, which is the
§5 root cause. The video is not used as evidence.

An earlier attempt is kept in `session/degraded_runs/`. It stopped in round 1
because the scene sent a system back press on Home after the spin screen had
already closed itself, and Android closed the app as it would on a phone. That
was a scene bug and has been fixed.

## 3. Transitions and first-session timings

The data comes from `first_a_light`, a fresh player on levels 1–20 with a
cold-booted emulator:

| Measure | Value |
|---|---|
| Launch → Home | 5.97 s (profile build, test harness included) |
| PLAY → first board | 4.49 s (first campaign segment and art warm-up) |
| NEXT LEVEL → next board, levels 1–19 | 2.46–3.07 s, median about 2.6 s, including any celebration dismissal by the scene |
| Frames over the whole 10-minute session | 24 805; build P50/P90/P99 3.7 / 9.2 / 23.9 ms; raster 18.1 / 34.4 / 64.1 ms |

On an emulator whose host-GPU path had degraded, the same transitions took
5–7 s, and the recording went black (`degraded_runs/`). Emulator results are
compared only within one boot.
