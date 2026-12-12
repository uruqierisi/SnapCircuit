# SNAP CIRCUIT — Phase 5.1: Premium visual overhaul

_Started 2026-12-12. Owner verdict on Phase 5: functionally accepted, visuals not
approved. This phase changes presentation only. The engine, solver, generator,
campaign, state, economy, persistence, branding and identifiers are untouched._

## 1. Pre-change analysis: Phase 5 build vs V5 references

Sources re-inspected before any change:
- All 17 V5 screenshots (`design-references/screenshots/`).
- The 125 s V5 video, sampled every 5 s.
- The 13 Phase 5 screenshots and the Phase 5 recording.

The V5 references, not the Phase 5 build, are the design target.

| # | Area | V5 reference | Phase 5 build | Gap to close |
|---|---|---|---|---|
| 1 | Composition | HUD (≈ 22 % of height), board directly beneath, tools bar at the bottom. No dead space between HUD and board | Large HUD (≈ 27 %), board vertically centred in the rest of the screen, large empty bands above and below | Compact HUD, board anchored under the objective strip, reserved toolbar region |
| 2 | Board width | ≈ 95 % of width; devices sit **on** the frame edge | 90 % at best, shrinking to ≈ 70 % with side terminals; devices float outside with stubs | Fit the whole assembly (frame + devices) to ≈ 90–94 % |
| 3 | Clipping | Never | **Level 16 Light: source and battery clipped on the left.** The frame was centred while terminals sat only on one side | Centre the whole assembly; test every level at several viewports |
| 4 | Light tiles | Saturated bodies, nearly flat, very soft bottom shade; white conduits ≈ 10 % wide with a fine dark edge | Saturated bodies with a thick bevel lip ("plastic block"); conduits 22 % ink band + stripe ("pipe") | Flat plate with hairline highlight; slim conductor; thinner ink edge (still ≥ 3:1) |
| 5 | Dark tiles | Slate plate, thin coloured rim, coloured corner tick, white conduits ≈ 9 % | Slate with a heavy coloured outline ("dashboard button") | Tinted surface, restrained rim, material shading |
| 6 | Powered path | Channel-coloured line with a lighter outline and soft glow; junction node at branches | Thick band with stripe; glow halo | Luminous core in a slim track, junction nodes, sparks on connect |
| 7 | Empty cells | Vent lines in the well | Same vents, visually loud | Subordinate recessed slot |
| 8 | Lock | Centred light plate with a padlock, over the junction | Heavy dark plate hiding the junction | Compact corner badge, reinforced frame, circuit fully visible |
| 9 | Devices | ≈ 0.6 tile, colourful, recognisable (bulb with filament, teal robot, green battery, fan, rocket, satellite) | ≈ 0.5 tile, grey icon-like art, detached channel dot | Larger illustrated devices, integrated channel plate, rich activation states |
| 10 | Channel identity | Corner symbol per tile; channel colour on powered lines | Symbol on badges and powered markers | Symbols integrated into device plates; powered chip on tiles |
| 11 | HUD | Logo, level, 5 hearts + "5/5", coins, settings; objective row with device icons; moves numeral | Same data at larger size, duplicate hearts + 5/5 | One compact bar, heart pips (no duplicate label), smaller moves block |
| 12 | Tutorial | Small chip under the board ("HINT · TURN THE MARKED TILE"), highlighted tile outline | Blue pill at the bottom of the screen, far from the board | Caption anchored to the board, highlighted tile with a tap indicator, dismissed on action |
| 13 | Rotation | Quick turn, small settle | easeOutBack overshoot | Fast ease-out, small magnetic settle, mechanical snap, port feedback |
| 14 | Victory | Coins fly into the balance, stars, device row; card covers the board | Generic modal over the board | Board stays visible; compact card; staggered stars; coins fly to the balance; skippable |
| 15 | Failure | Red card with device row, lives, retry; "-1 LIFE" float and broken heart in the HUD | Generic red modal | Compact card with device progress; heart-loss animation tied to the actual deduction |
| 16 | Tools bar | Five tools, bottom | None | Reserved region only (no fake controls; boosters are Phase 7) |

## 2. What changed

Only presentation changed. The engine, solver, generator, campaign data, session,
economy, persistence, progression, branding and app identifiers are untouched. The
pure modules gained no imports, and the campaign is byte-identical
(`generate_campaign --check`).

| Area | Phase 5.1 implementation |
|---|---|
| Layout | `BoardLayout` centres the **assembly** (frame + terminals, by visual bounds) and anchors it under the HUD. Terminals `0.76 × tile` on the rim, capped by the tile pitch (D-049) |
| Tiles | Precision Plate (D-048): flat plate, hairline highlight, soft bottom shade; dark tiles tinted 12 % toward their decor colour with a restrained rim |
| Conductors | `0.13 × tile` track (was 0.22), white wire in an ink track (light), recessed groove (dark), luminous channel core when powered, junction nodes |
| Empty cells | Quiet recessed slot with four faint pins |
| Locked | Steel face, corner brackets, compact corner padlock; shake with lifting shackle |
| Effects | `TileEffects`: magnetic snap pulse, connected-port flash (`PowerView.links`), entry sparks, short-circuit zap; beads along powered paths |
| Rotation | `MagneticSnapCurve` 190 ms: half the turn in the first quarter, ≤ 3 % overshoot, damped settle |
| Devices | New `DevicePainter` + `DeviceParts`: source, lamp, battery, fan, robot; integrated channel plate; wrong-channel/short warning; fan spin-up/coast; robot bob and blink; battery sequential charge; source idle pulse |
| HUD | One row (restart · hearts · LEVEL · coins · theme) + objective/moves row; heart-loss animation; rolling coin counter |
| Tutorial | Ring + off-centre tap ripple on the first step (or first locked tile); caption under the board; cleared on the first move (D-051) |
| Victory | Celebration on the board → docked card → staggered stars → moves and real coins → coins fly to the HUD balance → Next/Replay; tap to skip |
| Failure | Docked card: device progress icons, "Retrying uses 1 life · n lives left", Retry; heart loss shown when the life is actually deducted |
| Toolbar | 76 dp region reserved and empty (no fake controls) |

## 3. Tile-art treatments compared (§19)

Both treatments were implemented in the painter and captured in the running app
(`build/evidence/phase5_1/treatments/`: L16 and L50, light and dark, unpowered and
powered).

| | A · Precision Plate | B · Circuit Trace |
|---|---|---|
| Surface | Flat plate, hairline highlight | Same plate plus an engraved inner border |
| Conductor | Slim track, white wire, rounded elbow | Solid trace, 45° chamfer, solder pads at every port, via at each joint |
| 3×3–4×4 | Clean and premium | Readable, but busy |
| 5×5–7×7 | The path stays the dominant figure | Pads and vias form a dotted texture that competes with the path |
| Dark mode | Tinted plates, glowing core | Pads merge with the rims |

**Selected: A** (D-048). B's code was removed, and one coherent style ships.

## 4. Layout measurements and clipping fix (§3, §4)

Root cause of L16: the frame was centred and the terminals were added outside
it. A level with terminals on one side only pushed them past the edge.

Measured by `BoardLayout` (logical px; board area of the screen):

| Area | Level | Board | Tile | Terminal | Frame width | Assembly width | Side margins |
|---|---|---|---|---|---|---|---|
| 320 × 420 | L1 | 3×3 | 65.1 | 49.5 | 65.9 % | 93.7 % | 10.0 / 10.0 |
| 320 × 420 | L100 | 7×7 | 32.8 | 31.4 | 75.9 % | 93.5 % | 10.4 / 10.4 |
| 412 × 600 | L1 | 3×3 | 83.8 | 63.7 | 65.9 % | 93.7 % | 12.9 / 12.9 |
| 412 × 600 | L16 | 4×4 | 77.6 | 59.0 | 80.6 % | 93.5 % | 13.5 / 13.5 |
| 412 × 600 | L50 | 5×5 | 57.6 | 43.8 | 74.4 % | 93.5 % | 13.4 / 13.4 |
| 412 × 600 | L100 | 7×7 | 44.0 | 34.0 | 79.0 % | 93.8 % | 12.7 / 12.7 |

The frame alone is below 90 % whenever devices sit on both sides. The brief puts
the *whole assembly* at about 90 %, and here it is 93–94 %.

Regression tests (`test/game/board/board_layout_test.dart`) run all 100 levels on
six viewports (320×420, 360×470, 393×540, 412×600, 430×690, 560×640). They check:
- no visual bound outside the area;
- no two device arts overlapping;
- a minimum tile size (38 dp, except 36 at 360 wide and 32 for 7×7 at 320 wide);
- L16 centred as a whole;
- the board anchored to the top;
- the assembly using more than 80 % of the width.

## 5. Accessibility

- **Contrast:** every conductor track meets 3:1 against every tile surface. This
  now includes the tinted dark surfaces, which were added to `conduitSurfaces`, so
  the existing U-4 tests check them unchanged.
- **Semantics:** tile labels, HUD labels (level, lives, coins, devices, moves),
  victory stars, coins earned and device progress are kept or added.
- **Channels:** identity never relies on colour alone. A symbol plate is built into
  every device and source, and powered tiles carry the channel symbol.
- **Reduced motion:** `Motion.resolve` zeroes rotation, flashes, sparks, the heart
  loss, the star reveal and the coin counter. The coin flight is skipped and the
  balance updates at once. The guide ripple stops.
- **Touch targets:** HUD buttons are 48 dp. Tiles are at least 44 dp on a 412-wide
  phone, even on 7×7.

## 6. Performance (emulator, profile build — not a physical device)

`integration_test/performance_test.dart` ran on emulator-5554 (Pixel 10 image,
API 37, host GPU) in profile mode. The final run is in
`build/evidence/phase5_1/performance_emulator.json`. Two runs are shown because the
emulator's own floor moved a lot between them.

| Scenario | Run 1 raster p50 / p90 ms | Run 1 > 16.7 ms | Run 2 (final code) raster p50 / p90 ms | Run 2 > 16.7 ms | Build p50 / p90 ms (run 2) |
|---|---|---|---|---|---|
| Baseline: one spinner, no game | 15.3 / 18.2 | 25.9 % | **2.8 / 5.4** | 1.3 % | 1.0 / 1.9 |
| Idle 3×3 (L1) | 14.6 / 17.9 | 19.5 % | 5.0 / 16.8 | 11.2 % | 1.1 / 1.8 |
| Idle 5×5 (L50) | 15.2 / 18.3 | 23.1 % | 15.2 / 17.7 | 21.6 % | 1.6 / 3.8 |
| Idle 7×7 (L100) | 11.1 / 17.1 | 12.1 % | 15.6 / 17.3 | 19.8 % | 1.2 / 1.9 |
| Rapid taps 7×7 (24 taps, 120 ms apart) | 15.0 / 17.6 | 21.9 % | 14.6 / 17.7 | 16.7 % | 2.2 / 5.3 |
| Multi-channel solve + full victory (L64) | 14.1 / 17.4 | 16.0 % | 15.0 / 17.3 | 16.1 % | 1.7 / 3.9 |
| 10 level transitions | 14.2 / 17.8 | 18.4 % | 14.7 / 17.3 | 16.0 % | 1.4 / 3.3 |

Other measurements from run 2:
- All 24 of 24 rapid taps were accepted, and every tile's visual angle converged to
  its logical angle.
- Background flush took 0 ms. Save p50 was 31 ms, max 54 ms.
- RSS went from 212 to 263 MB.

**Reading, stated plainly:**
- The Dart side is light: build p50 is 1–2 ms and p90 at most 5.3 ms.
- In run 2 the emulator's floor was low (2.8 ms). The board scenarios from 5×5 up
  then cost about 15 ms of raster time at p50, which is close to the 16.7 ms
  budget, with 16–22 % of frames over it.
- On this emulator's host-GPU path, rasterising the board (blitted tiles, live
  devices, glow strokes and beads) is the cost centre. Whether a real GPU shares
  this profile is unknown.
- **60 FPS on a physical device has not been measured and is not claimed.**
- If a physical-device profile run shows the same pattern, the next optimisations
  are already identified: cache idle device art like the tiles, merge the glow
  strokes into the cached raster, and draw the beads in one batched pass.
- Physical-device profiling remains open (U-8 / O-5).

## 7. Tests

- **392 tests pass**, none skipped. That is the 368 from Phase 5 plus 24 new ones.
- No existing assertion was weakened:
  - The first rewrite of `board_layout_test.dart` dropped three Phase 5 checks. The
    pre-commit audit restored them verbatim: the all-sides fit for 3×3–7×7 with a
    frame wider than 60 %, tiles above 40 px for every level at 412×560, and the
    clamp at both ends. The all-sides check is now stricter: it uses the full visual
    rect instead of the art box.
  - The one deliberate change is the 10 px clamp probe. Terminals are now capped at
    92 % of the tile pitch (D-049), so a 10 px tile gets a 9.6 px terminal. The test
    asserts that exact value and still asserts both clamp bounds.
- New coverage:
  - clipping regression: all levels on 6 viewports;
  - `PowerView.links` reciprocity;
  - `MagneticSnapCurve`: no bounce, at most 3 % overshoot, fast start;
  - `TutorialFocus` and `TutorialGuideTracker`;
  - widget tests:
    - out of moves costs no life, and retry costs exactly one, with the heart-loss
      feedback shown;
    - the coin display is held until the flight lands and is never re-granted;
    - the victory reveal can be skipped. This was mutation-checked: the test fails
      when skipping is disabled;
    - the tutorial guide clears on the first move;
  - device painter states: wrong, celebrate, spin.
- Line coverage: 97.8 % overall, `lib/game/board` 97.2 %, `lib/features/gameplay`
  95.6 %.

## 8. Evidence (`build/evidence/phase5_1/`, local, not committed)

| File | Content |
|---|---|
| `01_l1_light_tutorial` … `18_tutorial_dark` | L1 light (tutorial) and dark, L10 light and dark, L16 light, L20 powered, L50 light and dark, L75, L100 light and dark, locked tiles (refusal mid-shake), multiple channels (L64), active devices (L41), victory celebration and card, failure, heart loss, dark tutorial (L2) |
| `treatments/` | A vs B treatment captures + `cmp_a.png`, `cmp_b.png` |
| `before/` | The 13 real Phase 5 screenshots |
| `before_after/` | 11 side-by-side pairs, Phase 5 on the left and Phase 5.1 on the right, including `l16_light_clipping_fix.png` |
| `phase5_1_gameplay_recording.mp4` | 62.9 s screen recording of the app only, real taps, final code. It shows the tutorial, rotation and snap, propagation, device activation, victory with the coin flight and level transition, failure and retry with heart loss, the switch to dark mode from the HUD, and advanced multi-channel play (L64 → L65). At about 44 s there is a blank frame of about 1 s while the test harness relaunches the app to load L64; that is a harness step, not app behaviour |
| `performance_emulator.json` | Raw performance report |

## 9. Known limitations

- **Board width on small boards:** with devices on both sides, a 3×3 frame is about
  66 % of the width. The assembly is still 94 %. Bigger tiles would push the
  devices off the screen.
- **Vertical space:** on tall phones there is free space between the board and the
  reserved toolbar region. The toolbar (Phase 7) and level-map navigation
  (Phase 6) will fill part of it. The board stays anchored to the HUD as specified.
- **Unimplemented devices:** devices beyond the v1 kinds (orb, drone, rocket,
  satellite in V5) are not part of the GDD v1 data. Each needs its own art when
  added.
- **Not covered yet:** sound, haptics and TalkBack walk-throughs are not part of
  this phase.
- **Unverified:** physical-device frame timing and iOS remain unverified.

## 10. Independent review

A separate code-reviewer agent reviewed the full diff. It found no CRITICAL or HIGH
issues and reported 3 MEDIUM and 5 LOW findings. Fixes:

| # | Finding | Resolution |
|---|---|---|
| M1 | The victory-skip test passed whether or not skipping worked | Rewritten. It asserts the last star is mid-reveal, taps the stars and asserts every star is at full opacity on the next frame. Mutation-checked |
| M2 | `CoinFlight` converted coordinates from its own render box before layout | Coordinates are now resolved against the overlay stack (`CoinFlight.measure`) |
| M3 | The flight could start while the card was still sliding in after an early skip | The flight starts once the card entry (`Motion.standard`) has finished |
| L4 | `tile_painter.dart` was over 400 lines | Beads moved to `tile_pulses.dart` |
| L5 | A one-second duration literal sat outside the theme | `Motion.countdownTick` |
| L6 | Allocations every frame (blit `Paint`, pulse sets, corner metrics) | Cached per tile. A regression in the metric cache (a single-pass iterator) was caught by the render tests and fixed |
| L7 | `TileEffects.active` was unused | Removed |
| L8 | The guide clears when the guided locked tile refuses the tap | Intended. Tapping the locked tile *is* the `locked_tiles` lesson (D-051) |

## 11. Quality gates (final tree)

| Check | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed .` | ✅ 0 changed |
| `flutter analyze` | ✅ No issues found |
| `flutter test --coverage` | ✅ 392 passed, 0 skipped; 97.8 % lines |
| Integration tests on emulator-5554 | ✅ `app_smoke_test`, `save_persistence_test`, `visual_evidence_test` (Phase 5 set), `phase5_1_evidence_test` (19 screenshots), `performance_test` (profile), `gameplay_recording_test` (62.9 s) |
| Campaign | ✅ `validate_campaign`: all 100 levels valid; `generate_campaign --check`: reproducible, JSON unchanged |
| `flutter build apk --debug` | ✅ |
| Architecture | ✅ pure modules untouched; no new dependencies; no new assets or permissions; identifiers unchanged |
| iOS | ⏳ not built (requires macOS) |
| Physical-device performance | ⏳ not measured |

## 12. Decisions

- D-048: tile treatment.
- D-049: assembly layout and the L16 fix.
- D-050: compact HUD, docked results, reserved toolbar, coin display hold,
  heart-loss trigger.
- D-051: tutorial scope.

**Phase 5.1 stops here for owner review. Phase 6 has not been started.**
