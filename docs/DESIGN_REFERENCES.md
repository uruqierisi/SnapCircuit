# SNAP CIRCUIT — Design Reference Inventory

_Inventoried 2026-12-12 (V5 set) and updated 2026-12-12 (official branding package). Source folder: `design-references/`. Files were only read, never modified._

> **Status: visual reference only.** The screenshot notes call the set
> "SNAP CIRCUIT V5 / UNITY CREATIVE REFERENCE". It was captured from a Unity
> simulation. We implement in **Flutter + Flame** (D-016): no Unity code, scenes,
> prefabs, shaders or exported runtime assets get reused. Behaviour described
> below is *observed*, not specified. The Master Development Prompt and GDD are
> authoritative wherever they differ.

## 1. Inventory

| # | File | Type | Size | Git |
|---|---|---|---|---|
| — | `SNAP_CIRCUIT_V5.mp4` | Gameplay video | 14.0 MiB | **ignored**, kept locally |
| — | `screenshots/README.txt` | Design-system notes | 734 B | tracked |
| — | `README.md` | Folder note (Phase 0, ours) | 463 B | tracked |
| 01 | `screenshots/01_Main_Menu.png` | Screenshot, Light | 138 KiB | tracked |
| 02 | `screenshots/02_Level_Selection_Light.png` | Screenshot, Light | 172 KiB | tracked |
| 03 | `screenshots/03_Gameplay_Light.png` | Screenshot, Light | 236 KiB | tracked |
| 04 | `screenshots/04_Settings_Light.png` | Screenshot, Light | 116 KiB | tracked |
| 05 | `screenshots/05_Settings_Dark.png` | Screenshot, Dark | 117 KiB | tracked |
| 06 | `screenshots/06_Gameplay_Dark.png` | Screenshot, Dark | 249 KiB | tracked |
| 07 | `screenshots/07_Defeat.png` | Screenshot, Dark | 149 KiB | tracked |
| 08 | `screenshots/08_Heart_Loss.png` | Screenshot, Dark | 171 KiB | tracked |
| 09 | `screenshots/09_Retry.png` | Screenshot, Dark | 237 KiB | tracked |
| 10 | `screenshots/10_Hammer.png` | Screenshot, Dark | 248 KiB | tracked |
| 11 | `screenshots/11_Hint.png` | Screenshot, Dark | 239 KiB | tracked |
| 12 | `screenshots/12_Undo.png` | Screenshot, Dark | 237 KiB | tracked |
| 13 | `screenshots/13_Shuffle.png` | Screenshot, Dark | 244 KiB | tracked |
| 14 | `screenshots/14_Free_Turn.png` | Screenshot, Dark | 240 KiB | tracked |
| 15 | `screenshots/15_Advanced_Gameplay.png` | Screenshot, Dark | 301 KiB | tracked |
| 16 | `screenshots/16_Victory.png` | Screenshot, Dark | 187 KiB | tracked |
| 17 | `screenshots/17_Level_Selection_Dark.png` | Screenshot, Dark | 190 KiB | tracked |

**Official branding package** (`design-references/branding/`, added 2026-12-12, **APPROVED**):
9 SVG + 9 PNG logo/icon/splash variants, `Brand-Preview.png`, `README.txt`. All
tracked in Git (small). Full technical validation: `docs/ASSET_INVENTORY.md` §1–3.
Usage rules: `docs/BRAND_GUIDELINES.md`.

Totals (V5 set): **17 V5 screenshots** (all 1080 × 1920 RGB PNG, ≈ 3.7 MiB), **1 gameplay
video**, **1 design-system note**. No ZIP archives and no standalone
design-system files (Figma, PDF, token files) were found, either in
`design-references/` or in the parent `ElevateUrBox/` folder.

### Video technical data (`ffprobe`)

`SNAP_CIRCUIT_V5.mp4`: 125.0 s · H.264 1080 × 1920 portrait @ 60 fps · AAC
stereo 44.1 kHz (has an audio track, useful for SFX/music direction) ·
≈ 940 kbit/s. SHA-256 prefix `b05ce9b1efc76a44` (lets us check the local copy
is unchanged).

## 2. Design-system reference (`screenshots/README.txt`)

| Token | Value |
|---|---|
| Reference resolution | 1080 × 1920 |
| Body font | **Space Grotesk** 400 / 700 |
| Display font (titles, numerals) | **Barlow Condensed** 700 |
| Tile corner radius | 10 % of tile size |
| Button radius | 17 px @ reference |
| Overlay/panel radius | 26–29 px @ reference |
| Primary | `#0066FF` |
| Gold (coins, stars) | `#FFD500` |
| Orange | `#FF5700` |
| Green | `#20D953` |
| Red (danger, defeat, hearts) | `#FF3045` |
| Violet | `#873BFF` |
| Light background / text | `#F3F4EF` / `#16242E` |
| Dark background / text | `#111923` / `#F7FAF7` |

Notes from the file:
- Milestone levels are sample levels, not a complete level catalogue.
- Undo and Shuffle have unlimited supply (∞ badge) and appear disabled when unavailable. **Not a production decision.** The owner deferred all booster economics to the GDD (D-026).
- Settings show Music and SFX on. Haptics is shown both off and on. Switching appearance does not change board state.

Both fonts are **approved** and bundled (`assets/fonts/`, SIL OFL 1.1, D-021).
The palette is **approved** and implemented as tokens (`docs/DESIGN_SYSTEM.md`).

## 3. Screen-by-screen observations

**App shell (all game screens).** The top bar has the logo mark, a "LEVEL n"
numeral and a settings gear. Below it: 5 hearts with an "n/5" label, and a
coin balance. Gameplay HUD: a "POWER DEVICES x/y" row with device icons and a
large "MOVES LEFT" numeral. A "TOOLS" bar at the bottom holds 5 boosters with
count badges, and "SCORE" sits on the right.

| # | Screen | Observed content |
|---|---|---|
| 01 | Main menu (Light) | Logo (blue rounded-square "S" mark + SNAP CIRCUIT wordmark), tagline, illustrated circuit with a power source and robot, "POWER YOUR WORLD", primary **PLAY · LEVEL 1**, secondary **Level map**, "7 devices to discover in the showcase". |
| 02 | Level map (Light) | "POWER JOURNEY / POWER LAB / Milestone showcase / WORLD 04 · ORBIT LAB". Vertical path with nodes 1 → 5 → 12 → 18 → 35 → 100 → 101 across sectors 01 STARTER LAB, 02 POWER WORKSHOP, 03 SYSTEMS LAB. "PLAY" tag on the current node. **DEVICE COLLECTION 0/7** strip. "Back to home". |
| 03 | Gameplay L1 (Light) | 3 × 3 board of coloured tiles (green, yellow, red, violet) with white conduit paths. Source (bolt) above the board, bulb destination below. Devices 0/1, 4 moves. |
| 04/05 | Settings modal | AUDIO & FEEDBACK: Music, Sound effects, Haptic feedback switches. APPEARANCE: Light / Dark / System segmented control. **Done** button. Close ×. |
| 06 | Gameplay L12 (Dark) | 5 × 5 board of dark tiles with coloured corner markers. Sources/destinations on several edges. Devices 0/2, 8 moves. Banner "MILESTONE PREVIEW · LEVEL 12". |
| 07 | Defeat | Red "OUT OF MOVES" panel: "1 of 2 devices powered", "5 lives left · Retry costs 1", **Retry level**, **Return to map**. |
| 08 | Heart loss | "−1 LIFE" floating text; heart counter animates 5 → 4. |
| 09 | Retry | L18 restarts at 4/5 hearts, 7 moves, toast "TRY AGAIN!". One tile shows a **padlock** (locked component). |
| 10 | Hammer | Hammer hits the locked tile. Toast "HAMMER · COMPONENT RELEASED". |
| 11 | Hint | One tile outlined in yellow with a rotate arrow. Toast "HINT · TURN THE MARKED TILE". |
| 12 | Undo | Toast "UNDO · +1 MOVE"; moves go back 6 → 7. |
| 13 | Shuffle | Toast "SHUFFLE · UNUSED COMPONENTS". Tiles not on the powered path get re-rotated. |
| 14 | Free turn | Toast "FREE TURN · NO MOVE SPENT". Rotated path highlighted orange. |
| 15 | Advanced L100 | 7 × 7 board with straights, corners, tees and **crosses**. Several sources and 4 destinations (rocket, battery, satellite, drone) on all edges. Several locked tiles, 14 moves. |
| 16 | Victory | "LEVEL COMPLETE! / ALL SYSTEMS ONLINE", 3 stars, "4/4 devices powered", FINAL SCORE 1,300, **+150** coins, **Continue**. |
| 17 | Level map (Dark) | All milestones 3-starred, node 101 "UNLOCKED", Device collection 7/7. |

**Video flow (125 s):** level map → L1 (Light) → L5 → settings → switch to Dark →
L5 solved → L12 complete (+50) → L18 out of moves → life lost → retry → boosters
demo → L18 complete (+75) → L35 complete (+100) → L100 complete (+150, coin fly-up
animation) → end card "SNAP CIRCUIT · ROTATE. CONNECT. IGNITE. · POWER LAB / V5".

## 4. Mechanics implied by the references (to be confirmed by the GDD)

- **Board sizes** grow by milestone: 3 × 3 (L1), 4 × 4 (L5/L18), 5 × 5 (L12/L35), 7 × 7 (L100).
- **Tiles** come in straight, corner, tee and cross shapes, each with 4-way connectivity and rotation in 90° steps. Locked tiles can't rotate until hammered.
- **Sources** (bolt) and **destinations** ("devices": bulb, robot, orb, battery, drone, rocket, satellite) sit on the board edges. The level is won when every destination is powered. Powered conduits glow in the source's colour.
- **Moves:** each rotation costs one move. When moves run out the player loses a life. Retry costs 1 life (5 max).
- **Boosters (5):** Hammer (unlock a tile, consumable), Hint (mark a tile to turn, consumable), Free turn (rotation without spending a move, consumable), Undo (∞), Shuffle (∞, re-rotates unused tiles).
- **Rewards:** score, 1–3 stars, and coins per level (+50 / +75 / +100 / +150 observed). Device collection unlocks at milestones.

## 5. Owner answers to the open questions (2026-12-12)

| # | Question | Resolution |
|---|---|---|
| Q-1 | Adopt Space Grotesk + Barlow Condensed and the palette? | **Yes.** Approved and implemented (D-021, D-022) |
| Q-2 | Is the V5 "S" logo final? | **Superseded** by the official branding package (D-019) |
| Q-3 | Undo/Shuffle unlimited? | **Not decided.** Booster economics are deferred to the GDD and must stay configurable (D-026) |
| Q-4 | Device/robot art: supplied or created? | **Original artwork required**, in a consistent geometric style. Placeholders must be clearly marked (ASSET_INVENTORY §7) |
| Q-5 | Video audio usable? | **Reference only.** Production audio must be original or licensed (D-027) |

## 6. Board-size observation vs approved direction

Board sizes 3 × 3 → 7 × 7 and the progressive introduction of sources,
receivers, branches and locked tiles are the **approved direction**. The exact
curve, level list and generation algorithm come from the GDD.
