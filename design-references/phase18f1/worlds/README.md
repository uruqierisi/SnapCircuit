# Phase 18F.1: world art handoff (§14.5)

This is a reference package for whoever produces the high-resolution world
artwork.

**Phase 18F.1 generated no new world illustrations.** The twenty world islands
in the game are still the approved 384 × 384 images from Phase 18.11. None of
them was upscaled, retouched or replaced. The Living World changes in 18F.1
are code-drawn light that sits on the existing art:
- the plaza rim at level 1;
- planned pad outlines;
- the energy wave.

This package describes what the replacement art has to satisfy. It is not
new art.

## Files

| File | What |
|---|---|
| `approved_worlds/world_01…20.webp` | Unchanged copies of `assets/art/worlds/`: 384 × 384 px, RGBA, transparent background, one floating island per world |
| `landmarks.json` | Per world: name, artwork theme, file, size, and the five landmark points (fractions of the image) in sector order, copied from `lib/features/menu/island/world_spots.dart` |
| `landmarks_sheet.png` | All 20 islands with the five landmarks numbered in the order the sectors light them |
| `runtime/home_c*_dark.png`, `home_c005_light.png` | Host renders of the real Home screen at 0, 1, 5, 30, 50 and 100 cleared levels of world 1 (dark), plus 5 levels in light. The current world's island is the small distant island at the lower right |

## The worlds

Names are canonical in `CampaignStructure.worldNames` (D-070). Each world has
500 levels in 5 sectors of 100 levels, and each restored sector lights one
landmark.

| # | Name | Artwork theme | Landmarks in sector order |
|---|---|---|---|
| 1 | Starter Power Grid | Cottage | transformer box, window, two poles, chimney |
| 2 | Relay District | Town | fountain, shop window, three pylons |
| 3 | Robotics Laboratory | Lab | conveyor, windows, tank, dish, dome |
| 4 | Battery Factory | Battery plant | garage, three cells, chimney |
| 5 | Neon Network | Neon city | storefront, gamepad sign, towers, bolt sign |
| 6 | High Voltage Station | Substation | hut, transformers, two pylons, the arc |
| 7 | Industrial Automation | Factory | conveyor, gears, windows, tanks, chimney |
| 8 | Solar Research Facility | Solar field | tower base, three panel rings, tower top |
| 9 | Fusion Laboratory | Dome | entrance pod, blocks, tank, tower, dome core |
| 10 | Underground Power Vault | Crystal vault | the vault, four crystal clusters |
| 11 | Quantum Circuit Center | Spire | three pods, the ring, the tip |
| 12 | Autonomous City | Rail city | fountain, train, two towers, the needle |
| 13 | Magnetic Core | Magnet | the core, two arcs, the floating rock, the pole |
| 14 | Orbital Power Station | Station | hub, pod, two panels, the dish |
| 15 | Deep Energy Reactor | Volcano | the core, three lava streams, the crater |
| 16 | Cryogenic Laboratory | Ice works | door, tank, dome, big tank, its cap |
| 17 | Electric Megacity | Metropolis | bridge, two towers, the spine, the tip |
| 18 | Advanced Fusion Grid | Plasma | front core, two orbs, the junction, the top orb |
| 19 | Infinite Power Network | Crystal grid | front, left and right crystals, centre, top |
| 20 | Ultimate Circuit Core | Citadel | the gate, two falls, the heart, the spire |

## Dimensions

| | Size |
|---|---|
| Existing (shipped) | 384 × 384 px, WebP, RGBA |
| Required master | 1536 × 1536 px, lossless PNG, RGBA, transparent background |
| Required shipped | 768 × 768 px WebP (quality 90), exported from the master |

The art is used at these sizes:
- Home distant island: 22 % of the screen width, decoded at 2×.
- Map header: 58 dp.
- World picker cards.

A 768 px source covers a 3× phone at the picker's largest size. It also
leaves room to use the island as a larger Home centerpiece later.

**Do not produce the 768 px files by upscaling the 384 px images.** They have
to be newly rendered from a master. An upscale is not an acceptable
deliverable.

## Powered and unpowered states

The game currently paints both states in code: it dims the unpowered parts
and adds light at the landmark points. Genuine art should supply both states,
so the light can come from the art itself:

1. **Unpowered base.** The island at dusk, with every light-emitting part
   off: windows dark, signs unlit, cores cold, no glow. Materials and
   silhouette are identical to the powered state.
2. **Powered overlay per landmark.** One transparent layer for each of the
   five landmarks, containing only that landmark's emitted light: glowing
   glass, lit signs, active cores, light spill on nearby surfaces. The game
   stacks these layers as the sectors are restored.
3. **Rim lights.** The blue rim band's light studs, as their own layer, so
   the game can switch them on with world progress.

All layers must share the base's canvas and registration exactly: the same
1536 px canvas, with no offsets.

## Recommended layer separation

| Layer | Content |
|---|---|
| `world_NN_base.png` | Full island, unpowered, including the rock underside and the rim band with its studs off |
| `world_NN_light_1…5.png` | Emitted light of landmark 1…5 only (additive, black or transparent elsewhere) |
| `world_NN_rim.png` | Rim stud light only |
| `world_NN_shadow.png` (optional) | Soft contact shadow under the island, for placement on Home |

## Landmark locations

Use `landmarks.json` and `landmarks_sheet.png`. The coordinates are fractions
of the image, so they survive a resolution change. If the new art moves a
landmark, update `WorldSpots.byWorld` in the same change. Its test,
`island_power_test.dart` ("every world has its own five landmarks"),
requires five points per world, all inside the image, each world with its
own layout.

## Reference-conditioned generation prompts

Each prompt has to be used **with the matching `approved_worlds/world_NN.webp`
as the reference image**. In Phase 18C, text-only generation drifted off the
house style. If the tool cannot take a reference image, do not use it for
these assets.

Shared prefix for every world:

> Isometric floating island game illustration, the same composition, camera
> angle, island shape, rock underside and white-and-royal-blue rim band with
> round cyan light studs as the reference image. Soft global illumination,
> clean stylised 3D render, crisp edges, rich but not noisy detail,
> transparent background, centred, the island filling about 92 % of the
> canvas width. No text, no logos, no characters, no UI.

Then add a world-specific line, for example:

- **World 1:** "A cosy cottage with a red tiled roof, a small green
  transformer box, two wooden power poles with cables and a chimney, in a
  lush garden. Unpowered: windows dark, transformer indicator off."
- **World 6:** "An electrical substation: a fenced yard of transformers, two
  steel lattice pylons and a small blue hut. Unpowered: no arc between the
  pylons, transformer lamps off."
- **World 15:** "A volcanic reactor: a steel reactor core set in a crater,
  three lava channels. Unpowered: lava dull and crusted, core dark."

For the other worlds, follow the same pattern from the table above: the
artwork theme, then its five landmarks, then the unpowered condition of each.

For each light layer:

> Same image, only the emitted light of [landmark] switched on, everything
> else identical.

Then extract the difference against the base as the light layer.

## Acceptance criteria

The artwork is accepted only if all of the following hold:

1. **Same composition.** Each island keeps the camera angle and silhouette of
   its reference. Overlaid at 50 % on the old image at the same scale, the
   rim and rock outlines match within about 3 % of the width.
2. **House style.** The 20 islands read as one set: the rim band, stud
   spacing, rock underside and lighting direction (upper left) are
   consistent.
3. **Landmarks.** All five landmarks exist and are recognisable, at the
   positions in `landmarks.json`, or the file is updated alongside.
4. **States.** The unpowered base has no emitted light, and each light layer
   contains only its own landmark.
5. **Technical.** Transparent background with no halo or fringe. Master
   1536 px, shipped 768 px. Each shipped WebP stays under about 160 KB, so
   the 20 together stay near 3 MB.
6. **Contrast.** The island stays readable on both the light sky and the
   dark night sky of Home (compare with `runtime/`).
7. **Originality.** The art is original or licensed. Record each file in
   `docs/ASSET_INVENTORY.md` with its source.
8. **No false claims.** Upscaled or retouched 384 px art is never described
   as new art.

Worlds can be delivered one at a time: each `world_NN.webp` is
independent, and replacing a file needs no code change. The layered
powered/unpowered system above does need new rendering code, which does
not exist yet.
