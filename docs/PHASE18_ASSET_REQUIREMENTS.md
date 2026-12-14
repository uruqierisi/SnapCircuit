# SNAP CIRCUIT — Phase 18 Asset Requirements

What the Phase 18 art set covers, what was generated but is not yet
placed, and what is still missing, with sizes and prompts so the owner
can generate the rest in the same style (D-074). Nothing here was bought.

## 1. Style lock (use for every new asset)

Append this to every prompt so new art matches the shipped set:

> Original premium 2.5D mobile game illustration, single object centred,
> isometric three-quarter view from slightly above, soft daylight from
> the top left, gentle ambient occlusion and a soft contact shadow.
> Materials: white glazed ceramic, royal blue enamel, polished gold rings
> and rivets, orange copper accents, glowing cyan energy glass. Chunky,
> rounded, toy-like but precise. Clean edges, no text, no logos, no
> watermark, no characters from existing games. Plain white background,
> object fills about 80 % of the frame.

Output: PNG, 1024 × 1024 for single objects (cut out with
`tool/art/cutout.py`), or a 3 × 2 sheet at 1536 × 1024 split with
`tool/art/split_sheet.py`. Record every generation with
`tool/art/fetch.py` (provenance in `tool/art/phase18_manifest.json`).

## 2. Shipped and in use

| Set | Files | Where |
|---|---|---|
| Home | island, day sky, night sky, six buildings | Home island, map and sky backdrops |
| Mascot Ohmi | idle, cheer, worried, point (blank visor) | Home, victory, out of moves |
| Devices | 31 | board, album, detail, HUD, Journey, unlock celebration |
| Boosters | 5 | store, HUD, daily, spin, Journey |
| Crates | spark, charge, surge, open | events, Journey, spin, crate opening, event celebration |
| Worlds | 20 islands | world picker, map header, Home, world celebration |
| Trophies | trophy, star | campaign and landmark celebrations |
| Icons | lives refill, daily gift | store lives row and purchase sheet, Daily rail button |

## 3. Generated, not yet placed (no new generation needed)

| File (`assets/art/rewards/`) | Intended place |
|---|---|
| `coin`, `coin_pile`, `coin_pouch`, `coin_vault`, `heart` | top bar and reward flights (today code-drawn; keep code where the icon is under 24 dp) |
| `booster_bundle`, `deal_box` | store rows and headers |
| `calendar`, `spin_rim` | Daily, Challenge and Spin rail buttons and sheets |
| `ribbon` | sector celebration banner |
| `world_locked`, `world_gate`, `beacon`, `signpost` (`assets/art/worlds/`) | map: locked world teaser, world gate between worlds, current-level beacon, sector signposts |

## 4. Still missing (prompts ready)

Priority 1 is what a player sees in every session.

| # | Asset | Size / format | View and content | Prompt (add the style lock) |
|---|---|---|---|---|
| 1 | Gameplay backdrop per world band (5 bands × day/night) | 1080 × 1920 PNG, opaque | Soft, low-contrast sky and distant islands, empty centre where the board sits | "Calm portrait sky backdrop for a puzzle board, distant floating power islands of the <band> theme at the edges, large empty soft-focus centre, low contrast" |
| 1 | Ohmi extra poses: sleeping (no lives), thinking (hint), holding trophy | 1024², blank visor | Same robot, same proportions as `mascot/idle` | "The same small white-and-blue lab robot with gold ring collar and a blank dark visor, <pose>, full body" |
| 2 | Tab bar icons: store, home, levels, devices | 256², transparent | Small chunky objects that read at 28 dp | "<object> icon, very simple silhouette, readable at small size" |
| 2 | Locked device silhouette frame | 512² | Album card for a device not yet collected | "Glass display case with a soft cyan glow and a gold lock plate, empty" |
| 3 | Store hero banners (Looks, coin packs if ever approved) | 1200 × 600 | Wide composition, left third empty for text | "Wide banner of <items> arranged on a ceramic pedestal, empty left third" |
| 3 | App store feature graphic and screenshot frames | 1024 × 500, 1080 × 1920 | Marketing only | Owner-directed; not part of the app bundle |

Everything code-driven stays code: tiles, current, sparks, glows, eyes,
power states, transitions and all text.

## 5. Budget note

All Phase 18 images came from the Figma plan's included AI credits. No
credits were purchased. If more art is wanted and the included credits
run out, the table above is the full brief.
