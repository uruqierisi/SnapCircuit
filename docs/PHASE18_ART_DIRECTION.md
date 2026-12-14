# SNAP CIRCUIT — Phase 18 Art Direction

Status: chosen and in production (D-074). The owner's visual acceptance
is still pending; nothing here is final until the owner approves it.

## 1. Problem (18.1 audit)

The Phase 17 build was polished but read as **procedural**: every
surface was a gradient panel, every object a flat code drawing in the same
line weight, and Home was a dashboard of cards around a small lab
diagram. Nothing had material, depth or a character; Light and Dark were
recolours of the same flat shapes. The baseline captures of the Phase 17
build (same tests, same emulator, isolated test id) are in
`build/evidence/phase18/baseline/`.

What stayed strong and is kept: the readable board, channel colours with
shapes (colour-vision safe), the economy and reward honesty, the HUD
layout, the button system, and the brand.

## 2. Studies

Three original directions were generated (Figma AI, D-074), all from the
same brief: portrait phone, room for UI at the top and bottom, the app
icon's materials. Images: `build/evidence/phase18/art_direction/`.

| Study | Idea | Strengths | Weaknesses |
|---|---|---|---|
| A. Bright ceramic lab | A sunlit white-and-blue laboratory interior around a glass reactor | Clean, premium, very "electrical" | An interior has no room to grow; a busy background fights the UI; reads as a wallpaper |
| B. Midnight workshop | A cosy inventor's workshop at night, amber lamps and cyan reactor | Atmosphere, warmth | Dark by nature, so Light Mode becomes a compromise; low contrast for overlays |
| **C. Diorama power island** | A floating miniature lab island in the sky, tilt-shift | A clear object to look at, built up over time; open sky behind the UI; works as day and night | Needs care so the island is not covered by buttons |

**Chosen: C.** It is the only direction that is both a *place* and a
*progress display*: the island grows with the player (buildings on its
pads), the world the player is in floats beside it, and the sky leaves
calm space for the top bar, the side buttons, the Journey card and PLAY.
Day and night are the same art (night sky plus a colour-matrix grade),
so Light and Dark get equal care without two art sets.

A and B are kept (images above) as alternatives if the owner prefers an
interior.

## 3. Visual language

- **Materials** (from the approved app icon): white glazed ceramic, royal
  blue enamel, polished gold rings and rivets, orange copper pipes and
  accents, cyan energy glass. Soft daylight from the top left, gentle
  ambient occlusion, a slight tilt-shift feel.
- **Shapes:** chunky, rounded, toy-like but precise. No gritty textures,
  no photo realism, no text inside the art.
- **Energy** is always cyan and always drawn in code where it moves
  (reactor glow, sparks, rim lights, board current), so art and gameplay
  light up the same way.
- **Silhouettes first.** Every device has its own silhouette that reads at
  24 dp on a 7×7 board; colour is never the only signal (channel symbols
  and the fault X stay).
- **Mascot Ohmi:** a small white-and-blue lab robot with a gold ring
  collar and a dark visor. The eyes are code: they blink, glance, smile
  when tapped or when the player wins, and worry on a loss.

## 4. Raster vs code

| Raster (WebP in `assets/art/`) | Code |
|---|---|
| Island, sky, buildings, mascot body, devices, world islands, crates, boosters, coins, trophies, store items | Eyes and expressions, reactor glow, sparks, beacon, rim and night lights, board tiles and current, device power states (grade, glow, pop, hover, fault flash), every effect and transition, all UI and text |

Code effects are drawn on top of the raster art at anchors stored as
fractions of the image (`IslandSpots`, `IslandPad`), so they stay
attached at any screen size.

## 5. Day and night

Light Mode = day sky. Dark Mode = night sky (stars, aurora) and the same
island under `ArtTones.night` (cooler, darker, higher contrast) with the
night lamps switched on. Overlays keep their own Light/Dark palettes and
their contrast tests.

## 6. Motion

One ticker per scene drives float, breathing glow, sparks and the beacon.
With reduced motion (system or in-app), time stops: the scene is a still
picture with the same information. Nothing animates to suggest a timer or
a reward that does not exist.

## 7. Performance budget

- 91 files, 2.5 MB on disk; images decoded at their display size
  (`cacheWidth`), devices decoded once at 224 px (about 6 MB RGBA for all
  31).
- Every static layer sits in a `RepaintBoundary`; only the effects
  painter repaints per frame.
- Measurements against Phase 17: `docs/PHASE18_PERFORMANCE_REPORT.md`.

## 8. Missing art

Anything not generated within the included credits is specified (size,
view, materials, prompt) in `docs/PHASE18_ASSET_REQUIREMENTS.md`.
