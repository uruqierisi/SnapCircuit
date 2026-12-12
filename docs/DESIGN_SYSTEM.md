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
| `LayoutTokens.boardWidthFraction` | 0.90 of available width |
| `LayoutTokens.tileGapFraction` | 0.04 × tile width |
| `LayoutTokens.minTouchTarget` | 48 dp |
| `LayoutTokens.maxContentWidth` | 560 dp (tablets/foldables, where Android 16+ ignores the portrait lock) |

## 5. Puzzle board and tiles

- The board is the hero. It takes **~90 % of width**, centred, with the HUD above and the tools bar below (V5 layout).
- Tile size = `(boardWidth − gaps) / columns`. For 3 × 3 to 7 × 7 on a 360 dp phone, tiles are about 104 → 44 dp, so even 7 × 7 meets the 44 dp thumb target. Larger boards need a GDD decision (zoom or scroll).
- Tiles are **square** with a 10 % radius, a visible 1-step bevel (`tileEdge`), and a clear gap. No pills.
- Conduits are thick strokes (about 18–22 % of tile width) with flat, geometric caps that align exactly at tile edges so connections read instantly. Shapes: straight, corner, T, cross. Rotation is 90° clockwise per tap.
- **Locked tile:** padlock glyph plus a muted body. It visibly refuses rotation (shake, `Motion.snap`).
- **Power source / receiver device:** sit outside the grid on the board edge, aligned to a row or column (V5). Sources carry their circuit colour.
- **Powered state:** the conduit fills with the source colour, a soft inner glow, and an energy pulse travelling at `Motion.powerFlowPerTile`. **Unpowered:** `conduitIdle` without glow. Never use colour alone; the glow and motion differ too (colour-blind safety).
- **Light-theme tile colouring (U-4, resolved, D-044):** saturated decorative tile bodies with conduits drawn as a navy ink band around a white core. The band faces the tile, so it meets 3:1 on every body colour. Powered: channel-coloured stripe inside the band plus a white outline. Dark: slate tiles with coloured rims; powered conduits use the channel colour, lifted to keep 3:1. `BoardStyle` holds every board role; `board_style_test.dart` enforces the contrast.
- **Channel identity without colour:** each channel has a `ChannelSymbol` (circle, diamond, square, triangle, hexagon, pentagon) on terminal badges and powered-tile markers.
- **Empty cells** are recessed vent slots in the board well, so playable tiles stand out.

## 6. Components

| Component | Spec |
|---|---|
| Primary button | Filled `primary`, `onPrimary` label (labelLarge), 6 dp radius, min 48 dp height, full-width in panels (V5 "PLAY · LEVEL 1", "Continue", "Retry level") |
| Secondary button | Outlined `border` on `surface`, `textPrimary` label |
| Text link | `link` colour, no underline, 48 dp hit area |
| Panel / dialog | `surface`, 10 dp radius, `Space.xl` padding, headline in Barlow Condensed. Victory panel has a `primary` header band. Defeat panel has a `danger`/`dangerSurface` header band |
| Settings rows | Icon + label + Switch (track `primary` when on, `border` off, white thumb). Appearance is a 3-way Light / Dark / System segmented control |
| HUD | Hearts + "n/5", coin balance, level numeral, "POWER DEVICES x/y" with device icons, "MOVES LEFT" numeral |
| Tools bar | 5 booster buttons with count badge. Disabled = 38 % opacity with no badge pulse. Selected = `primary` outline |
| Toasts / banners | Small `primary` capsule near the board edge (e.g. "HINT · TURN THE MARKED TILE"). Never covers tiles |

## 7. Iconography

- Use Material Symbols (rounded off, weight 600) for system icons: settings, close, sound, haptics, theme. Custom game glyphs (hammer, hint, free turn, undo, shuffle, heart, coin, star, padlock, bolt) are produced as **original SVG** in one consistent style: 2 dp-equivalent geometric strokes and flat fills in palette colours.
- **Original artwork only.** No third-party icon packs that need attribution in gameplay, and no V5 bitmaps.

## 8. Device artwork direction

- **Receivers** (lamp, robot, fan, battery, and later devices): flat geometric vector illustrations on a 48-unit grid, with a 2-tone body (tile/surface tones) plus one accent in the circuit colour when powered. Recognisable at 32 dp.
- **States:** unpowered (desaturated, no glow) → receiving (accent pulse) → activated (device-specific animation: lamp lights, fan spins, robot eyes on, battery fills) → completed (steady glow + check) → locked/unavailable (silhouette + padlock).
- **Themes:** each device gets a light-surface and a dark-surface variant, tuned for contrast, not inverted.
- **Format:** SVG sources, rendered in Flame as vector or pre-rasterised atlases at 1×/2×/3×. The list of required devices is in `docs/ASSET_INVENTORY.md` §6.

## 9. Motion and game feel

| Token | Value | Use |
|---|---|---|
| `Motion.press` | 90 ms | Button and tile press-down |
| `Motion.tileRotate` | 180 ms, `easeOutBack` | 90° rotation with slight overshoot ("magnetic snap") |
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
