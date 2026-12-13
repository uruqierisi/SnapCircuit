# SNAP CIRCUIT — Design System

_Status: **APPROVED direction**, tokens implemented in code (2026-12-12).
Brand rules: `docs/BRAND_GUIDELINES.md`. Visual references: `docs/DESIGN_REFERENCES.md`._

**Direction:** premium, modern, bold, vibrant, geometric, clean, technology-inspired,
for teens 13+ and adults.
**Avoid:** baby or pastel palettes, pill-shaped tiles, heavy rounding, plastic
materials, gradient overload, clip-art, clutter, dated mobile-game chrome.

## 1. Token architecture (code)

```
Palette (raw hex)            lib/app/theme/tokens/palette.dart
   └─► SnapColors            lib/app/theme/snap_colors.dart   ThemeExtension: semantic roles, light + dark
          └─► ThemeData      lib/app/theme/app_theme.dart     ColorScheme + component themes
Space / Radii / LayoutTokens / Motion   lib/app/theme/tokens/dimensions.dart
FontFamilies / AppTypography            lib/app/theme/app_typography.dart
```

**Rule:** widgets and Flame components use `context.snapColors`, `Theme.of(context)`
and the token classes. **No hex literals, magic radii or durations outside
`lib/app/theme/`.** Flame components receive colours from the hosting widget,
since Flame has no `BuildContext`. Token values are covered by
`test/app/theme/design_tokens_test.dart`.

## 2. Colour

### 2.1 Palette (`Palette`)

| Token | Hex | Source |
|---|---|---|
| electricBlue | `#0066FF` | brand (exact) |
| midnightNavy | `#080F1E` | brand (exact) |
| gold | `#FFD500` | V5 (exact) |
| orange | `#FF5700` | V5 (exact) |
| green | `#20D953` | V5 (exact) |
| red | `#FF3045` | V5 (exact) |
| violet | `#873BFF` | V5 (exact) |
| lightBackground / lightText | `#F3F4EF` / `#16242E` | V5 (exact) |
| darkBackground / darkText | `#111923` / `#F7FAF7` | V5 (exact) |
| lightSurface, lightSurfaceSunken, lightTile, lightBorder, lightTextMuted | `#FCFCF8` `#E4E8E4` `#F0F0EC` `#C8D0CC` `#546068` | sampled from V5 screenshots (±3/channel) |
| darkSurface, darkSurfaceRaised, darkBoardWell, darkTile, darkTileEdge, darkTextMuted, darkDangerSurface | `#202C38` `#283848` `#0C1820` `#182434` `#304054` `#A0B4C4` `#B42034` | sampled (±3/channel) |
| blueOnLight / blueOnDark | `#0052CC` / `#5C9DFF` | derived for text contrast (D-023) |

`Palette.circuitColors` gives the order power-source colours are assigned in: blue, green, orange, violet, gold, red.

### 2.2 Semantic roles (`SnapColors`)

| Role | Light | Dark | Use |
|---|---|---|---|
| background | `#F3F4EF` | `#111923` | Screen background |
| surface | `#FCFCF8` | `#202C38` | Panels, dialogs, cards |
| surfaceRaised | `#FFFFFF` | `#283848` | Raised controls, segmented selectors |
| boardWell | `#E4E8E4` | `#0C1820` | Recess behind the puzzle board |
| tile / tileEdge | `#F0F0EC` / `#C8D0CC` | `#182434` / `#304054` | Tile body / bevel edge |
| border | `#C8D0CC` | `#283848` | Dividers, outlines |
| textPrimary / textMuted | `#16242E` / `#546068` | `#F7FAF7` / `#A0B4C4` | Text |
| link | `#0052CC` | `#5C9DFF` | Tappable text (e.g. elevateurbox.com) |
| primary / onPrimary | `#0066FF` / `#FFFFFF` | same | Primary actions |
| success / warning / danger | green / orange / red | same; `dangerSurface` `#B42034` in dark | State colours |
| reward | gold | gold | Coins, stars |
| special | violet | violet | Rare/advanced elements |
| conduitIdle | white | `#F7FAF7` | Unpowered conduit stroke |
| scrim | navy 60 % | navy 70 % | Modal backdrops |

Dark mode is designed separately from light: deeper recessed board, lighter
raised surfaces, and a darker red surface for failure panels (from V5 `07_Defeat`).

## 3. Typography

| Role | Family / weight | Size (sp) | Use |
|---|---|---|---|
| displayLarge / Medium / Small | Barlow Condensed 700 | 72 / 56 / 44 | Victory, "OUT OF MOVES", big titles |
| headlineLarge / Medium / Small | Barlow Condensed 700 | 36 / 30 / 24 | Screen titles, panel titles |
| `AppTypography.numeral` | Barlow Condensed 700, tabular figures | 40 | Moves left, level number, score |
| titleLarge / Medium | Space Grotesk 700 | M3 default | Section headers, list titles |
| body (Large/Medium/Small) | Space Grotesk 400 | M3 default | Descriptions, settings |
| labelLarge | Space Grotesk 700 | M3 default | Buttons |
| `AppTypography.hudLabel` | Space Grotesk 700, +0.8 tracking, uppercase | 11 | "MOVES LEFT", "POWER DEVICES", "TOOLS" |

Bundled weights: Space Grotesk 400/700 and Barlow Condensed 700. Add a weight
only with a concrete need. Text must scale with the system font size up to
200 % without clipping in non-HUD UI. HUD numerals may clamp to 130 %.

## 4. Spacing, radii, layout

| Token | Value |
|---|---|
| `Space` | 2, 4, 8, 12, 16, 24, 32, 48 (4-pt grid) |
| `Radii.tileFraction` | **0.10** × tile width (approved range 0.08–0.12) |
| `Radii.button` | 6 dp (17 px @ 1080 reference ÷ 3) |
| `Radii.panel` / `Radii.board` | 10 dp (26–29 px @ 1080 ÷ 3) |
| `Radii.chip` | 4 dp |
| `LayoutTokens.boardWidthFraction` | 0.90 of available width (frame target) |
| `LayoutTokens.boardAssemblyFraction` | 0.94: frame **plus** sources and devices, full visual bounds (Phase 5.1) |
| `LayoutTokens.toolbarHeight` | 76 dp reserved under the board for the five-booster toolbar (Phase 7) |
| `LayoutTokens.tileGapFraction` | 0.04 × tile width |
| `LayoutTokens.minTouchTarget` | 48 dp |
| `LayoutTokens.maxContentWidth` | 560 dp (tablets/foldables, where Android 16+ ignores the portrait lock) |

## 5. Puzzle board and tiles

Shipped in Phase 5.1 (D-048 to D-051). Treatment: **Precision Plate**.

**Layout (`BoardLayout`).**
- The *assembly* is the frame plus the sources and devices on its edge. Its full visual bounds count: art, glow, channel plate and celebration ring, all within `terminalSize × visualHalf` of the terminal centre.
- The assembly is centred horizontally and anchored to the top of the board area, directly under the HUD. The largest tile is chosen so that the frame meets the 90 % target and the assembly stays within 94 % of the width and the full height.
- Terminals are `0.76 × tile` (34–84 dp), sit on the frame rim at `0.30 × terminal` from the edge, and never exceed 92 % of the tile pitch, so neighbours never overlap.
- `test/game/board/board_layout_test.dart` checks all 100 levels × 6 viewports (320 to 560 wide) for no clipping, no overlap, and minimum tile size.

**Tiles (`TilePainter`).**
- Square, with a 10 % radius.
- Surface:
  - Light: flat saturated plate with a two-stop gradient, a hairline highlight along the top, a soft bottom shade and a contact shadow. No bevels, gloss or thick outlines.
  - Dark: tinted slate (`surfaceFor`, 12 % of the decorative colour) with a restrained coloured rim.
- **Conductors:**
  - A track of `0.13 × tile` with a centre core of half the track width.
  - Light idle: a navy ink track with a white wire.
  - Dark idle: a light track sitting in a recessed groove.
  - Powered, light: the core takes the channel colour with a white-hot centre line and a pale halo.
  - Powered, dark: the track takes the lifted channel colour with a white core and a controlled glow.
  - Every track meets 3:1 on every surface, the tinted dark surfaces included (`conduitSurfaces`, U-4 tests).
  - Corners use a 0.22 elbow radius; tees and crosses get a junction node.
- **Locked tile:**
  - Steel face with corner brackets (reinforced) and a compact padlock badge in the top-right corner.
  - The conductor stays fully visible.
  - Refusal is a damped shake while the shackle lifts.
- **Empty cell:** a quiet recessed slot (pale in light, near-black in dark) with four faint pins. It never reads as a tile.
- **Markers:** dark tiles keep a small decorative tick. A powered tile shows its channel symbol in the corner. Decorative colours never carry rules.

**Live effects (`TileEffects`), never cached.**
- Mechanical snap: a 3.5 % scale pulse when a rotation lands.
- Port flash on every side that now connects (`PowerView.links`, from the engine's reciprocal connectivity).
- Sparks where power first enters a tile.
- A flickering zigzag on shorted tiles.
- Energy beads travelling along powered paths.

**Channel identity without colour.** Each channel has a `ChannelSymbol`. It is carried on a riveted plate built into each device and source, and on powered tiles.

**Tutorial guide.** On tutorial levels, a ring around the first step (from `WitnessPlanner`) or the first locked tile, plus an off-centre tap ripple, so the conductor stays visible. It never intercepts input and is removed after the first move.

## 6. Components

| Component | Spec |
|---|---|
| Primary button | Filled `primary`, `onPrimary` label (labelLarge), 6 dp radius, min 48 dp height, full-width in panels (V5 "PLAY · LEVEL 1", "Continue", "Retry level") |
| Secondary button | Outlined `border` on `surface`, `textPrimary` label |
| Text link | `link` colour, no underline, 48 dp hit area |
| Result card | Docked at the bottom over the booster region, max 360 dp, 10 dp radius, 4 dp accent edge (`primary` victory, `danger` failure). The board stays visible; a transparent barrier keeps taps off it. Victory: staggered stars, moves used/budget, the coins actually granted, Replay + Next; tapping skips the reveal; coins then fly to the HUD balance (display hold only; the save already happened). Failure: device progress icons, "Retrying uses 1 life · n lives left", Retry |
| Settings rows | Icon + label + Switch (track `primary` when on, `border` off, white thumb). Appearance is a 3-way Light / Dark / System segmented control |
| HUD | Compact (Phase 5.1): one row with restart · heart pips (no "n/5") · LEVEL n · coins (rolling counter) · theme; then "POWER DEVICES x/y" with 30 dp device icons and a "MOVES LEFT" block with a slim bar. Lost heart pops, cracks and fades with a "-1 LIFE" tag, triggered only by an actual decrease |
| Tools bar | Phase 7. Its 76 dp region is reserved and left empty (no placeholder controls). Spec: 5 booster buttons with count badge; disabled = 38 % opacity with no badge pulse; selected = `primary` outline |
| Toasts / banners | Small `primary` capsule near the board edge (e.g. "HINT · TURN THE MARKED TILE"). Never covers tiles |

## 7. Iconography

- Use Material Symbols (rounded off, weight 600) for system icons: settings, close, sound, haptics, theme. Custom game glyphs (hammer, hint, free turn, undo, shuffle, heart, coin, star, padlock, bolt) are produced as **original SVG** in one consistent style: 2 dp-equivalent geometric strokes and flat fills in palette colours.
- **Original artwork only.** No third-party icon packs that need attribution in gameplay, and no V5 bitmaps.

## 8. Device artwork direction

Shipped in Phase 5.1 (`DevicePainter`, `DeviceParts`). All devices are original procedural vector art on a 48-unit grid.

**Shared language.** Machined housings with a lit top edge, a deep lip and a contour (ink on light, shadow line on dark), rivets, and one functional coloured part. Each device carries a riveted channel plate with the channel's colour and symbol in its lower-right corner; there are no detached dots.

**Devices.**
- **Source:** teal generator. Its energy core in the channel colour pulses even when idle; it carries a bolt.
- **Lamp:** glass bulb on a threaded base. When powered, the filament glows and a breathing gold halo appears.
- **Battery:** four charge segments fill in sequence, then a shimmer climbs them.
- **Fan:** guarded blades. The component integrates spin speed, so the fan accelerates and coasts down.
- **Robot:** head and shoulders. When powered, it bobs, its eyes light up and blink, and its antenna blinks.

**States.**
- Inactive (steel, no glow).
- Active (above).
- Wrong channel or short: a blinking red warning chevron, from `ReceiverState.wrongChannel` / `conflicted`.
- Completed: a celebration ring.

**Themes and HUD.** Light and dark variants come from `BoardStyle` roles. HUD icons reuse the same painter without the plate.

## 9. Motion and game feel

| Token | Value | Use |
|---|---|---|
| `Motion.press` | 90 ms | Button and tile press-down |
| `Motion.tileRotate` | 190 ms, `MagneticSnapCurve` | 90° rotation: half the turn in the first quarter, ≤ 3 % overshoot at 70 %, damped settle (no bounce) |
| `Motion.portFlash` | 300 ms | Connected-port flash when a rotation lands |
| `Motion.spark` | 260 ms | Sparks where power enters |
| `Motion.starStagger` | 180 ms | Victory stars land one by one |
| `Motion.coinFlight` | 900 ms | Coins arc to the HUD balance |
| `Motion.heartLoss` | 900 ms | Heart pop, crack and fade |
| `Motion.snap` | 120 ms | Settle, lock refusal shake |
| `Motion.powerFlowPerTile` | 60 ms per tile | Energy travelling along a connected path |
| `Motion.standard` | 240 ms, `easeOutCubic` | Panels, toasts, theme crossfade |
| `Motion.emphasized` | 400 ms | Victory and defeat panel entrances |
| `Motion.reward` | 700 ms | Coin fly-up, star pops |

Principles: input is acknowledged on the **same frame** (press scale and haptic
fire before the animation). Animations never block the next tap: a rotation can
be re-tapped mid-animation and the queue resolves deterministically. Effects
never cover the board's connection points. Target 60 fps. Particle counts are
budgeted per effect.

**Reduced motion:** when `MediaQuery.disableAnimations` (OS setting) is on,
`Motion.resolve` returns zero. Rotations snap instantly, energy flow becomes a
fade, and particles and screen shake are off. Gameplay information is never
conveyed by motion alone.

## 10. Accessibility requirements

- WCAG 2.2 AA: text ≥ 4.5:1 and UI components ≥ 3:1. **Automated tests** enforce this for every text role in both themes.
- Never encode powered/unpowered or circuit identity by colour alone (glow, motion and patterns differ too).
- Touch targets ≥ 48 dp outside the board. Board tiles ≥ 44 dp.
- Respect the system text scale, reduced motion, and the haptics toggle.
- Semantics labels on all controls, including tiles: "Corner tile, row 2 column 3, unpowered".
- Theme: Light / Dark / System. The choice persists in SharedPreferences (`ThemeModeController`, already implemented).

## 11. Production direction: SNAP CIRCUIT Signature (Concept D, refined)

Approved by the owner and integrated in Phase 5.5 (D-055); designed in Phase 5.4
(D-054). The game screens use the Signature tokens in
`lib/app/theme/concepts/signature_{palette,tokens}.dart` (`SigPalette.forBrightness`,
`SigGeometry`, `SigMotion`, including `SigMotion.splash` 1800 ms). The components
live in `lib/game/board/` and `lib/shared/signature/`. The general tokens above
still serve Material defaults (licence page, snackbars). Booster tools use the
`notYet` state (dimmed, "SOON" lock badge) until their rules exist.

- **Tile meaning.** An unpowered tile is one neutral module (`tileFace`). A
  powered tile takes its channel's `energyBody` face, and its trace glows in
  `energy` with a white `core` inside a dark `casing`. A locked tile is steel
  (`lockedBody`) with bolts. No other colour on a tile carries meaning.
- **Geometry (`SigGeometry`, fractions of a tile).** Corner radius 0.10, gap
  0.06, trace 0.075, lit casing 0.21, band 0.135, core 0.05, chamfer 0.19, edge
  finger 0.24.
- **Board width.** 0.89 of the width; side devices from 54 dp down to 32 dp; a
  2 dp gutter. The board sits at 0.3 of the free height (`boardAlign`).
- **Motion (`SigMotion`).** Press 90 ms, turn 190 ms (`turnCurve`), reset
  320 ms plus a 14 ms stagger, pulse 150 ms per tile, result lift 420 ms. Reduced
  motion makes every state instant and removes pulses.
- **Contrast (tested).** Idle conductor against face ≥ 3:1. Energy against
  casing ≥ 3:1. Casing against every powered face ≥ 3:1. Powered face against
  idle face ≥ 1.8:1. Text meets AA on every surface.
