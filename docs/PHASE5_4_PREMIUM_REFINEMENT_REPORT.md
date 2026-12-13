# Phase 5.4: Premium Refinement of Concept D

_2026-12-13. Branch `design/phase-5.4-premium-refinement`, from
`design/phase-5.3-signature`. Decision D-054._

> **Status: awaiting owner approval.**
> - Concept D (refined) is still a design-lab candidate. It is not the
>   production design.
> - `main` is untouched. Production gameplay, the 100 levels, the economy, the
>   progression and the save are unchanged. Tests enforce this (§11).
> - Phase 6 has not started. Nothing was pushed or merged, and no money was
>   spent.

Run it with `flutter run -t lib/design_lab/main.dart`, then choose D.

## 1. Summary

Phase 5.3 delivered a coherent direction, but it read as a decorated
prototype:
- decorative colour on every tile;
- devices built on the same circle container;
- result panels covering the board;
- a NEXT button that looked disabled;
- synthetic, uneven sounds.

Phase 5.4 keeps the identity: navy tray, saturated energy, ivory and dark
traces, and the logo. It changes four things:
1. **Colour means power, and nothing else.** An unpowered tile is one neutral
   module (porcelain in light, slate in dark). A powered tile turns into its
   channel's colour, with a glowing PCB trace and pulses that travel the real
   path.
2. **Devices became objects.** Eleven distinct silhouettes, each with a contact
   block, a function animation and a collection detail view.
3. **Results never hide the board.** The board glides up above the victory and
   failure panels.
4. **Progression is visible.** A 100-level power-network map, a menu with sector
   progress, and sound effects balanced by loudness.

## 2. Before and after

There are 28 side-by-side sheets in `build/evidence/phase5_4/before_after/`.
They cover levels 1, 20, 64 and 100, multichannel, fully powered, locked, low
moves, victory, failure, devices, menu, map and collection, each in light and
dark.

| Area | Phase 5.3 | Phase 5.4 |
|---|---|---|
| Tile colour | Saturated colour per cell, regardless of power | One neutral idle module. Channel colour only when powered |
| Locked tile | Grey tile with corner brackets | Steel plate with bolts, distinct in both themes |
| Traces | Round tubes with ivory caps | PCB traces: constant width, 45° chamfers, edge fingers, vias. Lit: halo, dark casing, energy band, white core |
| Energy motion | Whole-path shimmer | Comets travel tile to tile in flow-depth order, only on engine-connected ports |
| Devices | Icons in identical circles | 11 unique silhouettes with contact blocks, off, powered, activation and fault states, and a detailed collection view |
| HUD | 5 hearts, boxed moves card | One heart with a count (cracks on loss), larger coin, borderless moves gauge with a scale pop |
| Results | Panel over the lower board | The board lifts above the panel, and the scrim covers only the panel area |
| NEXT LEVEL | Grey and inert for about 80 % of the sequence | Full colour and live from the first frame. It pops when the sequence completes |
| Map | Short decorative path | 100 levels in 10 named sectors, with an energised trace up to the current level and device milestones |
| Sound | 13 sounds, uneven loudness | 17 sounds balanced by RMS, a voice cap, retrigger gaps, and tested sound and haptics switches |

## 3. Tiles (§4)

- **Shape.** The corner radius is 10 % of the tile (target 8–12 %) and the gap
  is 6 %. The face has a gentle top light and the base a darker lip. That keeps
  the depth readable at 7×7 (47 dp tiles on a 411 dp phone).
- **States.** Idle, powered (per channel), shorted, locked, empty socket,
  pressed and hint, in both themes.
  - A shorted tile keeps the neutral face and shows a fault spark, so it never
    looks "powered".
- **Contrast (tested in `signature_theme_test.dart`, both themes):**

  | Pair | Minimum |
  |---|---|
  | Idle conductor against idle face | 3:1 |
  | Energy against casing | 3:1 |
  | Casing against every powered face | 3:1 |
  | Powered face against idle face | 1.8:1 (a large-area difference, on top of the trace contrast) |
  | Locked plate against both | distinct |

- **Colour-blind safety.** A multichannel level also shows a channel badge on
  each device, so channels never depend on hue alone.

## 4. Layout (§5)

- **Single source.** `SigBoardGame.layoutFor(scene, w, h)` lays out drawing,
  hit-testing, tests and the device drivers alike.
- **Width.** Measured for all 100 levels (`build/evidence/phase5_4/board_widths.csv`):

  | Screen (dp) | Board width share | Levels below 85 % |
  |---|---|---|
  | 393 × 851 (standard) | 85.1–89.0 % | 0 |
  | 411 × 914 (Pixel 10 emulator) | 85.9–89.0 % | 0 |
  | 600 × 960 (large) | 89.0 % | 0 |
  | 360 × 640 (compact) | 83.8–89.0 % | 61 |

  - On standard and tall phones the 85–90 % target is now a regression test
    (`signature_layout_test.dart`).
  - On a 360 dp phone, side devices (32 dp minimum) on both sides physically
    cap the board at 83.8 %. Shrinking devices further would hurt their
    readability more than the width gain is worth.
- **Placement.** The board sits at 30 % of the free height (`boardAlign`), so
  tall phones keep the board near the HUD instead of floating in the middle.
  The remaining slack sits above the booster tray.
- **No layout shift.** Overlays, moves states, booster selection and results
  never resize the board. Tests cover 4 screen sizes × levels 1, 20, 64 and
  100.

## 5. HUD, moves and boosters (§6, §9)

- **Lives.** One 30 dp heart with a count. On loss it cracks before the count
  drops.
- **Coin.** A 30 dp energy coin.
- **Moves gauge.** A borderless 72 dp charge ring on a track. The count changes
  with a scale pop. The label shows MOVES, LOW, LAST MOVE or NO MOVES, each with
  its own ring colour and icon.
- **Boosters.**
  - **Feedback.** A long press shows a tooltip naming the booster, its effect
    and "(design preview: no effect)". Selecting one plays a sound and a
    haptic. A locked booster plays the invalid sound.
  - **Semantics.** Each booster has a label and a hint for screen readers.
  - **Preview only.** The orange "CONCEPT D · DESIGN PREVIEW · BOOSTER RULES
    NOT ACTIVE" strip stays.

## 6. Devices (§7)

There are eleven procedural, original devices (`sig_device_kinds*.dart`), each
with its own silhouette:

| Device | Silhouette |
|---|---|
| Source | Hexagon |
| Lamp | Bulb |
| Robot | Robot head |
| Fan | Fan housing |
| Battery | Battery with bars |
| Neon | Neon tube |
| Industrial | Octagonal fan |
| Power cell | Crystal |
| Advanced robot | Scanner |
| Generator | Coils with arcs |
| Circuit core | Chip |

- **States:** off, powered, activation and fault. The activation animation
  shows each device's function: a fan spins, a lamp blooms, a robot blinks, the
  generator arcs.
- **Board and collection versions.** On the board, idle art is
  raster-cached and faces its connection side. The collection shows the large
  animated version, with a detail view: description, OFF / POWERED / FAULT
  preview, and "MILESTONE · LEVEL n".

## 7. Electrical effects and rotation (§8, §9)

- **Pulses.** They are built from engine data only: flow depth, plus port
  connectivity through `board.connects`. They show on single-channel powered
  tiles, so energy never leaks through an open port. Tests check this for
  levels 1, 5, 20, 36, 64 and 100, before and after solving.
- **Rotation.**
  - **Feedback.** Press feedback on touch-down (90 ms).
  - **Turn.** A 190 ms turn that starts at full speed and settles with at
    most 1.5° of overshoot (a magnetic snap, not a visible bounce). There is no
    wind-up.
  - **Rapid taps.** They accumulate the remaining angle: taps in one frame
    queue exact quarter turns, a mid-turn tap carries the undrawn angle
    forward, and the drawing always lands on the engine orientation (tested).
  - **Retry and replay.** Tiles turn back with a 14 ms stagger.
- **Reduced motion.** All of the above becomes instant, and pulses are removed.

## 8. Victory and failure (§10)

- **Board stays visible.** The board assembly (frame and devices) lifts above
  the panel (`SigResultLift`, 420 ms) and scales down only if it must. Tests
  check, for 4 sizes × 4 levels, that no tile or device rect intersects the
  panel.
- **Victory.** Stars land in sequence, a coin flies to the HUD while the reward
  counts up (the real `EconomyConfig` reward), and NEXT and replay are always
  live.
- **Failure.** The panel states the cost: "Retry uses 1 life · 4 of 5 left".
  Retry cracks the heart, then decrements it once. A test checks there is no
  double deduction.

## 9. Menu, map and other screens (§11–§13)

- **Main menu.**
  - **Play.** A large PLAY · LEVEL 45 button.
  - **Progress.** Sector name with a 10-segment bar and the star total.
  - **Destinations.** Map, Devices and Daily tiles.
  - **Attribution.** The exact text "Created by elevateurbox.com" in the footer.
- **Map.** A reverse-scrolling power network with 10 sectors of 10 levels each:
  - completed nodes are powered tiles with stars;
  - the current node is porcelain with an accent ring and a PLAY tag;
  - locked nodes are steel with a lock;
  - every 10th level is a device milestone on a tray pad.

  The map opens on the current level and reaches all 100 in both themes
  (tested). Each node has its own semantics label.
- **Other screens.** Collection, settings, pause, out of lives and splash were
  restyled for coherence.
- **Shared progress.** One constant (`SigProgressPreview`, level 45) feeds the
  menu, map and collection, so they agree. It is preview data, not save data.

## 10. Sound and haptics (§15)

- **Sounds.** 17 original WAVs, synthesised by
  `tool/design_lab/generate_sfx.py` (seed 54, reproducible):
  - tap, invalid, failure and ui are new;
  - loudness is balanced to three RMS tiers;
  - buzzes are low-passed;
  - a short synthetic room tail is added.
- **Playback.** At most 6 voices, with a retrigger gap per sound.
  Sound and haptics settings apply at runtime (tested with injected fakes).
- **Haptics.** These were not verified on hardware. An emulator cannot show
  haptics, and no claim is made.
- **Placeholders.** These are still placeholders. Before release, a sound
  designer should replace them, or licensed sounds should be used (owner
  decision).

## 11. Tests and gates (§19)

| Gate | Result |
|---|---|
| `dart format --set-exit-if-changed .` | clean |
| `flutter analyze` | No issues found |
| `flutter test` | **631 passed** (564 at the end of 5.3, plus 67 new). No existing test was weakened |
| `flutter build apk --debug` (production) | built |
| `flutter build apk --debug -t lib/design_lab/main.dart` | built |
| iOS | **Pending.** It needs macOS and Xcode (`docs/SETUP.md` §7) |

New coverage:
- pulses follow the engine;
- rotation: rapid-tap accumulation and reduced motion;
- result lift geometry, and panels never cover the board;
- the width target;
- NEXT never looks disabled;
- material contrast;
- sound and haptics switches, voice cap and retrigger;
- map reach and semantics;
- progress consistency.

Invariant tests:
- the campaign fingerprint (FNV-1a `8825325ae13c9a07`);
- a snapshot of win rewards;
- booster prices.

`git diff main` shows no change to `lib/game`, `lib/features`,
`lib/services`, `lib/main.dart` or `assets/levels`.

## 12. Performance (§18)

**These are Android emulator figures only (emulator-5554, x86_64, Android 17,
host GPU path), from a profile build, 3 s per case. No physical device was
measured, and 60 fps is not claimed on any device.**

| Case (light · dark) | Build p50/p95/p99 ms | Raster p50/p95/p99 ms | Total p50/p95/p99 ms | Frames > 16.7 ms |
|---|---|---|---|---|
| Baseline: one spinner | 0.9 / 1.8 / 5.9 | 3.9 / 17.7 / 20.4 | 10.6 / 24.7 / 35.9 | 17 % |
| L100 idle | 2.5 / 5.4 / 7.1 · 2.6 / 5.2 / 7.5 | 15.7 / 19.6 / 22.1 · 15.5 / 19.0 / 21.3 | 23.5 / 30.6 / 37.8 · 23.1 / 28.7 / 38.2 | 29 % · 23 % |
| L64 powered | 2.9 / 6.4 / 8.6 · 3.2 / 6.6 / 8.9 | 15.9 / 21.1 / 26.5 · 15.6 / 21.5 / 25.2 | 25.9 / 34.3 / 46.7 · 25.3 / 33.0 / 40.8 | 39 % · 32 % |
| L100 rapid taps (every 120 ms) | 3.4 / 6.8 / 9.2 · 3.0 / 6.1 / 7.6 | 15.8 / 22.6 / 28.0 · 16.1 / 20.8 / 25.2 | 27.1 / 40.3 / 45.5 · 26.5 / 35.1 / 41.2 | 39 % · 40 % |
| L100 victory with lift | 5.3 / 8.8 / 10.6 · 5.3 / 9.5 / 13.7 | 15.3 / 21.6 / 23.2 · 15.6 / 23.2 / 26.4 | 27.5 / 38.6 / 42.9 · 28.7 / 44.8 / 47.3 | 43 % · 43 % |
| Map scroll | 2.6 / 4.9 / 7.1 · 2.4 / 5.0 / 8.1 | 15.6 / 18.1 / 21.6 · 15.5 / 18.2 / 21.1 | 21.8 / 26.1 / 28.9 · 21.7 / 25.1 / 28.5 | 22 % · 25 % |

"Total" is Flutter's `totalSpan`, which includes vsync queueing. Raw data:
`build/evidence/phase5_4/performance_emulator_profile.json`.

**Reading:**
- **The emulator is the bottleneck.** The bare spinner already has a raster
  p95 of 17.7 ms. As in Phase 5.3, the emulator paces raster near 16 ms, so
  the D cases mostly measure that floor.
- **Cost against 5.3.** Static, powered and map cases stay within about 1 ms
  of that floor at p50, and their raster p95 of 18–21 ms matches 5.3's p90 of
  18–19 ms.
- **Heaviest cases.** The victory with lift and rapid taps reach a raster p99
  of 23–28 ms and a build p99 of up to 13.7 ms. These are the cases to
  re-measure first on hardware.
- **Next step.** A physical mid-range Android device (owner action) is needed
  before any frame-rate claim.

## 13. Evidence (§20)

Everything is local in `build/evidence/phase5_4/`, which is gitignored:

| Item | Content |
|---|---|
| `screens/` | 62 on-device screenshots (1080×2424): 31 shots × light and dark |
| `before_after/` | 28 sheets comparing 5.3 (left) with 5.4 (right) |
| `video/` | 4 real-play recordings (emulator, silent, 720×1616), described below |
| `board_widths.csv` | Width share, tile and device size for every level × 4 screens |
| `performance_emulator_profile.json` | Raw §12 data |

The 31 screenshot shots are:
- levels 1, 5, 10, 16, 20, 36, 50, 64, 75 and 100;
- partial, multichannel, fully powered, locked, low moves, last move, booster
  selected, victory, failure and heart loss;
- devices and device close-up, boosters;
- menu, map, settings, collection, device detail, splash, pause and out of lives.

The four recordings are:

| File | Length | Content |
|---|---|---|
| `showcase_60_90s.mp4` | 62.7 s | Menu, L1, L20, boosters, multichannel, fail and retry, L64, map, collection, detail |
| `light_session.mp4` | 65.7 s | Full light-theme session |
| `dark_session.mp4` | 63.7 s | Full dark-theme session |
| `victory_failure_retry.mp4` | 37.1 s | L5 victory, then L20 and L10 failures with retry and heart loss |

The drivers are in `integration_test/phase5_4_{evidence,showcase,perf}_test.dart`.
The recordings use real taps at human pace, with nothing sped up.

## 14. Known limitations and placeholders

- **Device art.** It is procedural code art. It is good enough to judge
  direction, but a commercial illustrator is recommended for the final eleven
  devices and the map milestone art.
- **Text.** Sector names, device descriptions and milestone levels are
  placeholder text, to be confirmed with the GDD.
- **Small boards.** On 3×3 boards with side devices, the devices are small
  relative to the tiles (32–54 dp against 108 dp tiles).
- **Compact phones.** On 360 dp phones, side-device levels reach 83.8 % of the
  width (§4).
- **Host previews.** The `SIG_PREVIEW` renderer cannot draw `Image.asset`, so
  the logo is missing there. It is correct on the device.
- **Platforms.** Sound is a placeholder and haptics are unverified on hardware.
  iOS is unverified.

## 15. Owner decisions needed

1. Approve Concept D (refined) as the production art direction, or request
   another pass.
2. Device and map art: keep procedural art, or commission an illustrator (paid,
   owner decision).
3. Audio: commission a sound designer or license a pack (paid), or keep the
   synthesised set.
4. Physical-device performance measurement on a mid-range Android phone.
5. After approval: port D into `lib/game/board/` and remove the lab (Phase 6
   prerequisite). Phase 6 stays blocked until then.
