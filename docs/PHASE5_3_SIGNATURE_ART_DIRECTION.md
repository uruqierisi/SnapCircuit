# Phase 5.3 — Concept D "SNAP CIRCUIT Signature": art direction

_Branch `design/phase-5.3-signature` · 2026-12-13 · status: **awaiting owner
review — not approved**_

Concept D is a fourth art direction, built because none of Concepts A, B or C
was approved. The owner's brief asked for a synthesis of three things: A's
saturated colour and electrical identity, B's activation effects, and C's
modern readability. It also had to be a substantial redesign rather than a
refinement of A. Like A–C it lives only in the isolated design lab (D-052,
D-053). Production gameplay, economy, progression and saves are unchanged.

Run it: `flutter run -t lib/design_lab/main.dart`. The lab opens on Concept D.
The drawer switches between A, B, C and D, light and dark, and any of the 100
campaign levels. It also has a *Previews* catalogue (every evidence state), a
*Sound & haptics* page, and toggles for reduced motion, sound and haptics.

---

## 1. Direction

**"A toy-grade circuit board."** Every tile is a chunky, saturated, bevelled
plate seated in a dark navy tray. The tray is the board's single visual anchor
in both themes. Conductors are thin ivory traces with round solder pads, not
pipes. Energy is an inner glow that runs *inside* a dark casing along those
traces, so a lit path reads as electricity on any tile colour. Devices sit in
sockets on the tray rim, and each shows *what it does* when powered: the lamp
glows, the fan spins, the robot's eyes light up, the battery fills.

The design goals, in priority order:
1. **The board is the hero.** Larger tiles, a dark tray and minimal chrome
   around it.
2. **Readable at a glance.** One conductor style, high-contrast pads and
   junction nodes, and non-colour channel badges.
3. **Rewarding.** Spring rotation, propagating energy, sparks at junctions,
   device animations, and a staged victory.
4. **Calm when idle.** The unpowered board is already colourful, so the
   screen is attractive before the first tap.

## 2. What changed relative to A, B and C

| Area | A · Industrial | B · Neon | C · Modern | **D · Signature** |
|---|---|---|---|---|
| Tile body | flat colour + hazard trim | outline only | white / solid blue | saturated bevelled plate, sheen, 11 % radius |
| Board base | dark steel frame | blueprint grid | none | **navy tray** with rim, same in both themes |
| Conductor | thick gold pipe | thin neon line | thick grey band | **thin ivory trace + round pads**, dark casing when lit |
| Energy | flat blue fill | blurred glow, costly | solid blue | inner glow in casing + white core, **propagates by flow depth** |
| Devices | metal discs, small | outlined icons | flat icons | **socketed objects** that animate their function |
| Moves | black box | box | blue box | **segmented charge ring** with LOW / LAST MOVE / NO MOVES labels |
| Objective | text + icons | text + icons | text + icons | "POWER UP n / m" + live device chips with ✓ |
| Victory | static card | static card | static card | staged: snap → energy → devices → rays → stars one by one → coins fly → NEXT |
| Boosters | toolbar | toolbar | toolbar | chunky slots, count / price / `LV n` badges, 6 states |
| Locked tile | hazard stripes | hatching | padlock | desaturated slate + **corner clamps** (shape cue) |

D keeps A's saturation and its electrical vocabulary (pads, nodes, sockets),
B's light and activation motion, and C's spacing, type scale and calm
surfaces.

## 3. Tokens (`lib/app/theme/concepts/`)

- `signature_palette.dart`: `SignaturePalette.light` / `.darkMode`.
  - Six tile materials: blue, orange, violet, green, gold, red. The pattern
    `materialAt(r, c)` never repeats a colour on a horizontal or vertical
    neighbour (tested).
  - Six energy colours, which are never tile materials (tested), so a tile's
    colour can never be read as channel ownership.
  - Plus tray, groove, inlay, contact, text, accent, coin, heart, danger,
    warning, success, hint, shell and scrim.
  - Dark `backgroundTop` is Midnight Navy `#080F1E`, so the approved dark logo
    (opaque background) blends with no visible box.
- `signature_tokens.dart`:
  - `SigGeometry`: tile radius 0.11, gap 0.055, tray pad, groove / inlay
    widths, board width 0.88, device scale and limits.
  - `SigMotion`: rotate 230 ms with an anticipation curve, energy 55 ms per
    tile, spark 320, connect 280, shake 300, celebrate 520, star step 210,
    coin flight 760, panel 320, heart loss 900.
  - `SigType`: number, headline, label, body and button styles in the bundled
    Barlow Condensed / Space Grotesk.
  - `SigRadii`.

No hex values or durations exist outside `lib/app/theme/`.

## 4. Tiles

- **Body:**
  - A cached raster (`SigTileArt.body`) with a top bevel, a vertical
    gradient, a sheen and a rim.
  - A 5.5 % gap separates tiles.
  - The radius is 11 % of the tile (inside the 8–12 % target; tested for
    3×3 to 7×7).
- **Track:**
  - Idle: a dark groove holding a thin ivory conductor that ends in round
    solder pads at each port.
  - Lit: a soft halo, a dark casing (1.12 × groove), energy (0.8 ×) and a
    white core.
  - Junctions on tees and crosses get a node.
- **Types and states.** All of these were captured on device:
  - types: straight, corner, tee, cross, empty;
  - states: locked (desaturated slate, corner clamps, refuses with a shake
    and costs no move), unpowered, powered, selected (white focus ring),
    rotating (spring), hint (gold ring + tap cue), invalid tap (shake + red
    flash), conflicting channels (red casing + short flicker).
- **Channel identity without colour.** Every multichannel device carries a
  `ChannelSymbol` badge (circle / triangle / square / diamond …), and the
  objective chips repeat it.

## 5. Devices (11, all procedural and original)

Power source, basic lamp, mini robot, cooling fan, energy battery, neon
lamp, industrial fan, power cell, advanced robot, energy generator, circuit
core.

- Each sits in a socket ring, with the object at 74 % and a symbol badge.
- States: off, powered (it performs its function), hint, wrong channel,
  celebrate.
- Galleries: `18_devices_*` (off / on), `18b_devices_closeup_*` (96 dp,
  powered), and the lamp state strip.
- Cards use the full names. Every gallery renders without overflow at 320 dp
  with the real fonts (tested).

**Honest limitation.** These are *procedural vector drawings* made in code
(`sig_device_kinds*.dart`), not commissioned illustration. They are
consistent, scalable, cheap to render and original. They also look good on a
board at 40–70 dp. At large sizes they read as clean icon art rather than
production-quality illustration. If the owner wants illustrated devices (for
the menu hero, collection or store art), that needs an illustrator or a
licensed asset pack. That is a paid service and needs owner approval (§13).

## 6. Boosters

- The five tools (hammer, hint, free turn, undo, shuffle) are drawn in
  `sig_booster_art.dart`.
- Slot states:
  - available (count badge);
  - selected (gold ring + caption explaining the tool);
  - pressed;
  - unavailable (`LV n` lock badge, from `EconomyConfig.boosterUnlockLevels`);
  - empty (coin price from `EconomyConfig.boosterCost`);
  - activating (burst).
- In the lab, tapping a slot selects it and shows its caption. The next tile
  tap plays the activation state. **Booster rules are not active.** The
  orange tag says so, and the tap still performs a normal rotation through
  the real engine.

## 7. HUD

There are two rows above the board.
- **Row 1:** pause, LEVEL n, five hearts (one cracks and fades when a life is
  really spent) and the coin balance (the coin target for the reward
  flight).
- **Row 2:** the moves emblem and the objective.
  - The **moves emblem** is a segmented charge ring with a large number. It
    has four states, and each has a label as well as a colour:
    MOVES, LOW (warning glyph), LAST MOVE (pulsing) and NO MOVES (✕).
    Thresholds: low ≤ max(2, ⌈25 % of budget⌉), critical = 1, zero = 0
    (tested).
  - The **objective** is "POWER UP n / m" with live device chips that get a
    ✓ when powered.

The HUD and tray scale up to 1.16× on tall screens and shrink uniformly
below 380 dp wide (`SigScaled`), so nothing clips at 320 dp (tested).

## 8. Layout

- `SigLayout.fit` sizes the board from the board area alone. Overlays live in
  a separate Stack layer, so **the board never moves when victory, failure
  or pause appears.** This is tested: the board rect is identical across all
  overlays.
- **Width.** With no devices beside it, the tray frame takes **88 %** of the
  width (target 85–90 %, tested). With devices on the left or right edge, the
  device sockets need room, so the frame drops to about 70–80 % on 20:9
  phones. All 100 levels are tested on four screen classes (320×568,
  393×851, 412×915 and 800×1280): no device or tile is clipped and no device
  overlaps a tile or another device.
- Devices are seated *on the rim* (42 % inside the frame) rather than
  floating outside it. This took back about 15 % of board width compared
  with the first draft.
- **Result panels** dock at the bottom and include the system navigation
  inset. They cover the lowest row and any bottom device. This is deliberate,
  because the alternative is moving the board. The board stays visible above
  them.

## 9. Animation and game feel

- **Rotation:** 230 ms with anticipation and overshoot
  (`Cubic(0.34, 1.32, 0.64, 1)`), a press-scale, and a "snap" sound and
  haptic at rest.
- **Energy:** `SigEnergy` diffs the engine's `CircuitAnalysis` after each
  move.
  - Newly powered tiles light outward in flow-depth order (55 ms per step).
  - Disconnected tiles fade out.
  - Sparks fire at junctions and devices.
  - Devices switch on when the energy arrives (cue `deviceOn`).
  - Everything is driven by the real analysis; nothing lights that the engine
    does not power (tested on five levels).
- **Victory timeline** (2.6 s, skippable by tap):
  1. the final snap;
  2. energy propagation;
  3. device celebration and a board sweep;
  4. panel and rays;
  5. three stars arriving one by one (a sound each, only for stars earned);
  6. coins flying to the HUD balance, which counts up;
  7. NEXT LEVEL enables.

  The reward comes from `EconomyConfig.winReward` (tested).
- **Failure:** the OUT OF MOVES panel shows device progress and "Retry uses
  1 life · n of 5 left". RETRY cracks one heart, *then* decrements the
  preview lives and restarts (GDD §8). Only the preview counter changes.
- **Reduced motion:** energy settles instantly, with no shake, spring or rays
  (tested).

## 10. Accessibility

- **Contrast (tested in both themes):**
  - text on every surface ≥ 4.5:1;
  - tray text and accent buttons ≥ 4.5:1;
  - idle conductor against every tile groove ≥ 3:1;
  - energy against the casing ≥ 3:1.
- **Not colour-only:**
  - moves states have labels;
  - locked tiles have clamps and are desaturated (tested);
  - channels have symbol badges;
  - powered devices have a ✓ in the objective.
- Semantics labels cover lives, moves, objective, boosters and buttons.
- Reduced-motion toggle in the lab.

## 11. Assets

| Asset | Size / format | Use | Themes | Origin / licence |
|---|---|---|---|---|
| `assets/design_lab/branding/01-primary-logo.png` | 2048×1536 PNG | splash, menu (light) | light | **byte-identical copy** of the approved brand file (verified with `cmp`); not modified |
| `assets/design_lab/branding/05-dark-background-logo.png` | 2048×1536 PNG | splash, menu (dark) | dark | byte-identical copy of the approved brand file |
| `assets/audio/design_lab/*.wav` (13) | 44.1 kHz mono 16-bit WAV, 4–101 KB | rotate, snap, connect, junction, disconnect, device_on, wrong, booster, victory, star, coin, heart_loss, retry | both | **original**, synthesised by `tool/design_lab/generate_sfx.py` (numpy, seed 53, reproducible) |
| Tiles, devices, boosters, icons, effects | procedural (Canvas), rasterised at runtime | everything on screen | both | original code, no external art |

Rendering requirements:
- Tile, track and idle-device rasters are built once per tile size and
  palette with `toImageSync`, then blitted.
- Only the energy overlays, sparks and animated devices draw live.

All assets are listed in `docs/ASSET_INVENTORY.md` (Phase 5.3 section).

**Audio caveat.** The sound effects are simple, functional synthesis (tones,
noise bursts, chirps), suitable for judging *timing and character*. They are
not final sound design.

## 12. Performance

**All figures are from the Android emulator (emulator-5554, x86_64, software
GPU path), in a profile build. No physical device was measured, and 60 fps is
not claimed on any device.**

How it is built:
- Tile bodies, idle tracks, lit tracks and idle devices are rasterised once
  with `toImageSync` and blitted.
- Blur appears only in the lit-track halo (baked into the cached raster) and
  the victory rays.
- Per frame, only the energy overlays, sparks, animated devices and HUD
  widgets draw live.

`integration_test/phase5_3_signature_perf_test.dart` measures 3 s per case.
`phase5_2_concepts_perf_test.dart` was re-run in the same emulator session for
A, B and C.

| Case (same session) | Raster p50 / p90 ms | Frames > 16.7 ms | Build p50 ms |
|---|---|---|---|
| Baseline (one spinner) | 15.9 / 17.8–18.2 | 33 % | 0.7 |
| **D · L100 idle, light / dark** | **16.1 / 18.2 · 16.2 / 18.6** | 38 % · 35 % | 2.2–2.5 |
| **D · L64 powered, light / dark** | **16.3 / 19.3 · 16.5 / 19.1** | 41 % · 47 % | 3.2 |
| **D · L100 victory sequence, light / dark** | **16.8 / 20.3 · 17.1 / 20.7** | 52 % · 53 % | 5.0–5.4 |
| A · L100 idle, light / dark | 16.3 / 23.4 · 17.8 / 23.5 | 47 % · 59 % | 3.3–3.8 |
| A · L64 powered, light / dark | 17.2 / 25.1 · 17.6 / 25.1 | 56 % · 63 % | 2.2–2.9 |
| B · L64 powered, light / dark | 38.0 / 45.2 · 37.5 / 44.6 | 100 % | 1.8–2.1 |
| C · L100 idle, light / dark | 16.3 / 18.9 · 16.1 / 19.1 | 41 % | 1.6–1.9 |
| C · L64 powered, light / dark | 17.1 / 19.6 · 17.4 / 20.6 | 57 % · 63 % | 1.4–1.7 |

**Reading:**
- In this session the emulator's floor was about 16 ms: an empty spinner
  already misses 16.7 ms on a third of frames. Only *relative* cost is
  meaningful.
- D's static and powered boards cost about 0.2–0.6 ms of raster p50 over
  that floor. That is level with C and lighter than A at p90. B's powered
  board costs over twice as much.
- D's heaviest moment is the victory sequence (rays, stars, coin flight over
  a powered 7×7 board): p90 about 20.5 ms, build p50 about 5 ms.
- **The floor is unstable.** An earlier D run the same day measured a 1.5 ms
  baseline but about 16 ms for every D case (raw data:
  `concept_d_performance_emulator.json`). The emulator appears to pace frames
  near 16 ms, so these numbers bound relative cost only.
- A physical mid-range Android device is needed before any frame-rate claim
  (owner action).

Raw data is in `build/evidence/phase5_3/`:
- `concept_d_performance_emulator.json`
- `concept_d_performance_emulator_run2.json` (the table)
- `concepts_abc_performance_same_session.json`

### 12a. Recordings

These are real play, captured with `adb shell screenrecord` while
`integration_test/phase5_3_showcase_test.dart` taps tiles at a human pace in
a profile build. They are not accelerated, interpolated or edited. Each file
starts with about 4 s of a plain background while the recorder starts.

| File | Resolution | Duration | Frames | Average fps (variable rate) |
|---|---|---|---|---|
| `video/concept_d_showcase_720.mp4` (**the 45–60 s showcase**) | 720×1616 | 47.6 s | 965 | 20.3 |
| `video/concept_d_showcase_1080.mp4` (same script, full resolution) | 1080×2424 | 47.1 s | 479 | 10.2 |
| `video/concept_d_gameplay_light.mp4` | 720×1616 | 65.9 s | 1369 | 20.8 |
| `video/concept_d_gameplay_dark.mp4` | 720×1616 | 62.6 s | 1290 | 20.6 |

Coverage:
- **Showcase:** menu → L1 tutorial victory → L20 victory → booster selection
  on L36 → L41 multichannel (dark) → L20 out of moves → heart loss and retry
  → solved again → level map.
- **Light and dark sessions add:** splash; L10; the locked-tile level (dark);
  map, collection, settings, pause and out-of-lives screens.

The 1080×1920 / 60 fps target was **not met**. The emulator's software
`screenrecord` encoder is the limit:
- It reaches 6–11 fps at the native 1080×2424 and roughly 20 fps at
  720×1616, with peaks of 49 fps in the 720 showcase.
- The earlier Phase 5.1 recordings on this emulator averaged 10–12 fps.
- `screenrecord` records variable frame rate, so still moments add no frames.
- It captures **no audio**. The sounds played on the device during capture,
  and can be heard in the lab's *Sound & haptics* page.
- The emulator offers no haptics.

A physical device capture would be needed to show true motion at 60 fps.

## 13. Testing

- **New tests:** 150, in `test/design_lab/signature_*_test.dart`.
  - Layout: all levels × 4 screens; the 85–90 % width share; device
    separation; 3×3–7×7; the board stable across overlays; hit testing.
  - Moves thresholds and labels.
  - Theme contrast in both themes; locked recognition; materials vs energy;
    neighbour colours.
  - Energy follows the engine; propagation order; fade-out; reduced motion.
  - Preview isolation: the lab imports no save, progression, storage or
    feature code, and production never imports the lab.
  - All Concept D files are under 400 lines.
  - Every preview renders with no overflow at 320 dp and 412 dp in both
    themes, with the **real bundled fonts** loaded.
  - Interactive play: a rotation through the engine with sound cues; the full
    victory with the real reward and the star count; out of moves → retry
    costs exactly one preview life; a locked tile refuses without spending a
    move; booster selection; reduced motion.
- **Totals:** 564 tests (414 existing + 150 new), all passing. Format and
  analyze are clean.
- **On device (emulator):**
  - `phase5_3_signature_test`: 56 screenshots;
  - `phase5_3_showcase_test`: four recordings;
  - `phase5_3_signature_perf_test`: profile timings.

## 14. Known weaknesses

1. **Device art is procedural** (see §5). It is good at board size, but icon
   quality at large sizes.
2. **Side-terminal levels** leave visible empty space above and below the
   board on tall phones, because the board is width-bound by the device
   sockets.
3. **Result panels cover the bottom row and bottom device.** This is
   intentional, so the board never moves. A shorter panel or a "peek" state
   could reduce it.
4. **Collection and level map are previews.** Milestone names ("MILESTONE
   n") are placeholders, map stars are sample data, and the out-of-lives
   countdown is static.
5. **The boosters are visual only.** No booster rule is wired in the lab.
6. **Sound is functional synthesis**, not final audio.
7. **Recordings are silent and below 60 fps.** The emulator's `screenrecord`
   captures no audio. Its software encoder, not the app, limits the frame
   rate (§12a). No physical device was available.
8. **Nothing was verified on iOS** (Windows host).

## 15. Decisions needing owner approval

1. **Approve, revise or reject Concept D** as the art direction. It is *not*
   selected. A, B and C remain available in the lab.
2. **Device artwork:** keep procedural devices, or commission or license
   illustrated ones (paid, so it needs approval).
3. **Audio:** keep synthesised placeholders for now, or commission or license
   a sound set (paid, so it needs approval).
4. **Result panel coverage:** accept panels that cover the bottom row (board
   fixed), or prefer a smaller panel.
5. **Moves thresholds** (LOW at 25 % of budget) and the 11 % tile radius are
   provisional design values.
6. Only after approval: port the chosen concept into `lib/game/board/` and
   production screens, delete the lab, and then Phase 6.
