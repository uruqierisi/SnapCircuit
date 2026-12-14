# Phase 17 Art Direction and Asset Production Specification

> Owner brief (Phase 17 continuation, §5): no paid artist and no spending
> at this stage. Build a cohesive original art direction with the tools
> available. Where high-quality custom illustration cannot be produced
> with those tools, give the owner a precise production specification.
> Never present generic placeholders as production illustrations.

## 1. What the game looks like today, stated plainly

Every visual in SNAP CIRCUIT is **original and drawn in code**: Flutter
`CustomPainter` vector art (devices, tiles, the Home laboratory, icons,
medals, crates, effects) plus the owner-approved brand package and app
icon. No stock art, no AI-generated bitmaps, no third-party illustration.
Inventory: `docs/ASSET_INVENTORY.md`.

That gives a consistent, sharp, theme-aware and very light style (the
release APK carries no illustration bitmaps). It is **not** hand-painted
illustration. The Home laboratory, the device album and the world
identity are clean flat-vector scenes, not the painterly, deeply lit
artwork of top-grossing casual games. This document fixes the direction
the code already follows. §5 specifies the illustration work that needs a
human artist when the owner chooses to fund it. Nothing in the build is
labelled or described as final commissioned art.

## 2. The direction: "Power Lab"

The player is an engineer in a bright, friendly electrical laboratory.
Everything is a physical object you could touch: machined tiles in a deep
tray, devices with housings, rivets and glass, energy that behaves like
light.

| Pillar | Rule | Where it shows |
|---|---|---|
| Tactile objects | Every interactive thing has a lit top edge, a lip and a contact shadow. Buttons have a pressed depth. | Tiles (`SigTileArt`), `SigButton`, hub discs, medals |
| Energy is light | Powered paths glow in their channel colour with a white core. Light, never paint, carries the meaning. | Lit tracks, pulses, crackles, the charging tray rim, the backdrop motes |
| Calm frame, lively board | Screens stay quiet so the board and rewards carry the motion. Ambient motion is slow, sparse and below 10 % of the screen. | Gameplay backdrop, Home lab, shine on PLAY |
| Honest rewards | A reward animation always follows a saved change and shows the real amount. | Coin flights, rolling counters, crate opening, Looks celebration |
| One family | One stroke weight per size class, one corner family (`SigRadii`), one shadow, one type pair. | `signature_tokens.dart`, `DESIGN_SYSTEM.md` |

### 2.1 Colour

- **Brand and surfaces:** `SignaturePalette` (light and dark), WCAG AA
  enforced by tests.
- **Six energy channels:** the only saturated colours on the board. Each
  is paired with a symbol so colour is never the only cue.
- **Cosmetic looks** (Phase 17.9) reorder or re-tint *materials* (tray,
  tile face, rim, backdrop tint) and permute the same six accessible
  channel colours. Every board × world × palette combination passes the
  contrast tests (`test/app/theme/cosmetic_looks_test.dart`).
- **Metals:** bronze, silver and gold (`MedalColors`) only for
  achievement medals and premium frames.

### 2.2 Type

Barlow Condensed 700 for display and numbers, Space Grotesk for labels
and body (bundled, OFL).

### 2.3 Motion and feel (implemented in Phase 17.3–17.4)

| Moment | Behaviour | Code |
|---|---|---|
| Tap a tile | Press-down on the same frame; the tile lifts off its socket with a shadow, turns with a magnetic overshoot, lands with a snap flash | `SigFeel.shadow/liftAt/snap`, `SigBoardGame._landed` |
| Power flows | Pulses travel in flow order; powered conductors crackle briefly at deterministic, rare moments | `SigPulses`, `SigFeel.crackle` |
| Receivers light | Device activation bloom; the tray rim charges with the lit share | `SigDeviceArt`, `SigFeel.charge` |
| Victory | Surge along the circuit, the equipped victory effect, stars, coins flying into the counter | `SigVictoryBurst`, `SigCoinFlight` |
| Claim a reward | Coins fly from the claimed node to a header counter that rolls up | `SigRewardFlight`, `SigRollingCoins` |
| Open a crate | Charge and rattle, lid burst with rays and sparks, contents rise one by one | `SigCrateOpening` |
| Idle screens | Home lab machines and robots; PLAY shine; gameplay backdrop pulses and motes | `SigLabScene`, `SigShine`, `SigPlayBackdrop` |

All ambient motion stops under reduced motion (OS setting or the in-game
option). Gameplay information is never carried by motion alone.

## 3. What stays code-drawn by design

The board, tiles, energy, HUD, icons, medals, frames, crates and all
effects stay vector code. They must scale to any screen, swap with every
cosmetic look and theme, and animate per frame. Bitmaps would break all
three. An artist's role for these is **reference and refinement** (§5.4),
not replacement.

## 4. Known visual gaps (not hidden)

1. **Home laboratory:** a clean vector scene, not a lush painted
   environment. It is the screen that most decides the "premium" first
   impression.
2. **World identity:** the 20 worlds differ by name, tray hue (world
   skins) and device. There is no painted world backdrop per world.
3. **Device album:** the 30 devices are consistent vector icons. A
   collection screen benefits from richer hero renders.
4. **Store listing art:** no feature graphic or promotional key art
   (publication is not authorised yet).

## 5. Asset production specification (for the owner, when funded)

General terms for every commission:

- **Licence:** exclusive, perpetual, worldwide, all media; transfer of
  copyright to ElevateUrBox, with source files. No stock, no AI-generated
  imagery, no traced references. The artist warrants originality.
- **Never** alter, redraw or recolour the logo or the app icon
  (`docs/BRAND_GUIDELINES.md`). Do not copy Magic Sort, Gardenscapes or
  any other game. They are quality references only.
- **Palette:** colours from `SignaturePalette` (light and dark). Energy
  colours only on energised elements.
- **Delivery:** layered source (PSD/Affinity/Figma) plus exports named
  `snake_case`, sRGB, PNG-24 with alpha or lossless WebP. Each file gets
  a row in `ASSET_INVENTORY.md` before it ships.
- **Acceptance:** both themes (or a theme-neutral piece). Text and HUD
  stay legible over it (AA contrast for overlaid text). The total added
  APK size is reported.

### 5.1 Home "Power Lab" backdrop (highest impact)

| Item | Spec |
|---|---|
| Deliverable | 2 painted backgrounds (light, dark) with separable layers: far wall and window, mid machinery, floor, foreground props |
| Size | 1440 × 3120 px master (portrait 9:19.5); safe area for the top bar (top 14 %) and the PLAY/Journey zone (bottom 26 %) kept calm |
| Animation hooks | The reactor, conduits, robots and sparks stay code-animated on top. Leave their silhouettes as empty slots matching `LabLayout` (coordinates supplied from `lib/features/menu/lab/lab_layout.dart`) |
| Budget | ≤ 600 KB per theme as WebP |
| Integration | `LabBackdropPainter` replaced by an image layer behind `LabLivePainter`; no logic change |

### 5.2 World backdrops (20)

| Item | Spec |
|---|---|
| Deliverable | One painted vignette per world (names: `CampaignStructure.worldNames`), theme-neutral, low contrast |
| Size | 1080 × 1080 px, centred subject, soft edges; used at ≤ 12 % opacity behind the gameplay board and on the Journey and world-skin cards |
| Rule | The board area must stay calm; no detail in the central 70 % at full strength |
| Budget | ≤ 80 KB each (WebP) |

### 5.3 Device hero renders (30)

| Item | Spec |
|---|---|
| Deliverable | Hero render per device for the album detail and the collection celebration: the existing vector design as the model sheet, rendered with material depth |
| Size | 768 × 768 px, transparent, 3/4 view matching the current icon's silhouette so players recognise it |
| States | Unpowered and powered (glow baked separately on its own layer) |
| Budget | ≤ 60 KB each |

### 5.4 Refinement pass on code-drawn art (artist as reference)

A model sheet per device and per tile material (steel, walnut,
blueprint, porcelain, carbon, brass), with light direction, edge
highlights and shadow shapes, at 4× scale. The code painters are then
tuned to match. No bitmaps ship from this item.

### 5.5 Store key art (only when publication is approved)

Google Play feature graphic 1024 × 500 px, and 8 portrait screenshot
frames 1080 × 1920 px with captions. Built from real gameplay captures;
no promised features that do not exist.

### 5.6 Rough effort for planning (estimate, not a quote)

| Item | Effort (artist days) |
|---|---|
| 5.1 Home backdrop, two themes | 6–9 |
| 5.2 World vignettes ×20 | 10–15 |
| 5.3 Device heroes ×30 | 12–18 |
| 5.4 Model sheets | 4–6 |
| 5.5 Store art | 3–4 |

## 6. What changed in Phase 17 (continuation)

- Board feel: lift, shadow, snap flash, crackle, charging tray rim
  (`lib/game/board/sig_feel.dart`, `sig_board_layers.dart`).
- Ambient gameplay backdrop (`sig_play_backdrop.dart`).
- Reward motion: flying coins with rolling counters, staged crate
  opening (`sig_reward_flight.dart`, `sig_crate_opening.dart`).
- Looks shop with live previews and an unlock celebration; looks applied
  to the board, the victory effect and the profile and Home badge.
- Profile redesign: player card in the equipped frame, metal achievement
  medals, emblem tokens, record book.
- PLAY shine on Home.
