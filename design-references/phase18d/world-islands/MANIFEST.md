# Phase 18D — World island artwork package

Prepared for the owner (Phase 18D §10). **No new island art was generated
in Phase 18D** and nothing here is upscaled.

## What exists

| | |
|---|---|
| Runtime islands | 20 × `assets/art/worlds/world_NN.webp`, 384×384, decoded once at 384 px (`worldRasters`, about 11.8 MB of textures for all twenty) |
| Masters | four generated sheets, `build/art18/raw/worlds_sheet_1…4.png` (1536×1024, six 512 px cells each; gitignored), Figma file `UIgPoCtGFusyCksEfN26Cw`, nodes `3:2`–`3:5` (`tool/art/phase18_manifest.json`) |
| Native island size in the masters | **400–495 px** on the long side (measured on the alpha, table below) |
| Home island | `assets/art/home/island.webp`, already 1024×1024 (separate art) |

No 768 px (or larger) original exists anywhere in the project, the build
folders or `design-references/`. A 768 px island therefore needs new,
reference-based generation; resizing the 384 px or ~450 px art would only
interpolate it. A 512 px re-cut of the masters was considered and not done:
`tool/art/split_sheet.py` fits each subject to the canvas, which would have
upscaled most islands by 1.03–1.22×.

## Contact sheet

`contact_sheet_runtime_384.jpg` — all twenty runtime islands with their names.

## Islands

Colours: the four dominant colours of each runtime island (median cut).

| # | World | Runtime file | Native in master (px) | Dominant colours | Description |
|---|---|---|---|---|---|
| 01 | Starter Power Grid | `assets/art/worlds/world_01.webp` | 421×425 | #84914E, #2E4E53, #80593A, #E2D6C2 | Red-roofed cottage, wooden power poles and a green transformer box among pines; the gentle starting island. |
| 02 | Relay District | `assets/art/worlds/world_02.webp` | 432×449 | #765C4D, #334B61, #A8AA9B, #8C886B | A small town square with a fountain, blue- and red-roofed houses and three lattice relay towers strung with lit cable. |
| 03 | Robotics Laboratory | `assets/art/worlds/world_03.webp` | 425×451 | #2D4769, #58768E, #8CA4B0, #EDEAE9 | White-and-blue robotics plant with glass windows, robot arms, a conveyor of blue crates, a radar dish and a coolant tank. |
| 04 | Battery Factory | `assets/art/worlds/world_04.webp` | 437×465 | #7C593D, #2F4550, #A1875E, #A0BA89 | Orange factory with three green-glowing battery silos, copper pipes, a striped chimney and a yellow forklift. |
| 05 | Neon Network | `assets/art/worlds/world_05.webp` | 446×449 | #263872, #5D4677, #6D629A, #988AB4 | Night district of purple-blue towers with neon signs (game-pad and lightning motifs), magenta and cyan glow. |
| 06 | High Voltage Station | `assets/art/worlds/world_06.webp` | 440×448 | #5B676D, #82898D, #37475C, #CFD8DC | Two steel pylons with a cyan arc between them over a fenced substation of transformers and a small control hut. |
| 07 | Industrial Automation | `assets/art/worlds/world_07.webp` | 456×472 | #6C5F4A, #888D74, #304B5C, #EAE2CC | Brick-and-blue works with brass gears, conveyor rollers and a white steam stack. |
| 08 | Solar Research Facility | `assets/art/worlds/world_08.webp` | 452×474 | #ECC165, #585E5E, #9BB6B5, #82918C | Field of tilted blue solar panels around a white tower with a glowing gold tip on sandy ground. |
| 09 | Fusion Laboratory | `assets/art/worlds/world_09.webp` | 459×458 | #3E5A68, #5E909D, #79BEC7, #B9C6C7 | Glass dome over a cyan plasma ring, white lab modules and a slim antenna tower. |
| 10 | Underground Power Vault | `assets/art/worlds/world_10.webp` | 457×487 | #606A5E, #3F484A, #A8997C, #659997 | Rocky mountain with a round brass vault door and blue crystals growing from the stone. |
| 11 | Quantum Circuit Center | `assets/art/worlds/world_11.webp` | 440×490 | #415964, #6C887F, #91B9B2, #E6E7D9 | Gold-and-white spire wrapped in floating cyan rings over a circuit-patterned plaza with fountains. |
| 12 | Autonomous City | `assets/art/worlds/world_12.webp` | 454×495 | #385867, #567D83, #77A3A7, #ABBBB8 | White-and-blue towers with green terraces, sky bridges and a cyan transit ring. |
| 13 | Magnetic Core | `assets/art/worlds/world_13.webp` | 405×454 | #3A3C6F, #7B69A4, #B3204E, #9D93B8 | Giant red-and-silver horseshoe magnet over a violet energy field, dark stones floating around it. |
| 14 | Orbital Power Station | `assets/art/worlds/world_14.webp` | 421×492 | #25315F, #06113B, #425A94, #7689B3 | Space station with blue solar wings and a radar dish under a clear star-filled dome. |
| 15 | Deep Energy Reactor | `assets/art/worlds/world_15.webp` | 423×472 | #402F3E, #D4BB90, #89655C, #693A30 | Lava field with a glowing orange reactor core, cracked basalt and a smoking vent. |
| 16 | Cryogenic Laboratory | `assets/art/worlds/world_16.webp` | 429×469 | #5D8DBE, #344D80, #7CCAEC, #EDFAFD | Snow and ice blocks, blue cryo tanks, frosted pipes and crystal shards. |
| 17 | Electric Megacity | `assets/art/worlds/world_17.webp` | 425×479 | #5D5355, #70767E, #254675, #DABB97 | Dense night skyline of lit glass towers with warm windows and a central spire. |
| 18 | Advanced Fusion Grid | `assets/art/worlds/world_18.webp` | 432×455 | #5E5A64, #25426A, #7C869A, #63C4ED | Three violet fusion rings joined by cyan conduits on a dark metal deck. |
| 19 | Infinite Power Network | `assets/art/worlds/world_19.webp` | 402×403 | #45757A, #708095, #6FAAB1, #BFD1D7 | A lattice of glowing cyan cable between crystal-topped nodes on a pale stone plateau. |
| 20 | Ultimate Circuit Core | `assets/art/worlds/world_20.webp` | 421×461 | #A7915E, #687456, #C6B77B, #FAEAB0 | A gold-and-white crystal palace around a radiant core, waterfalls of light falling from its rim. |

## Shared identity (every island)

- One floating disc: a white rim band with a **blue stripe and evenly
  spaced cyan lights**, a grassy or themed top, and a rocky underside that
  tapers to a point. Keep this base exactly; it ties the twenty worlds
  together.
- Three-quarter isometric view from slightly above (about 30°), the disc's
  long axis horizontal, light from the upper left, soft ambient occlusion,
  no cast shadow on the background.
- Stylised, polished 3D miniature look (the same family as the device art,
  the store and Ohmi); saturated but not neon except world 05 (neon by
  theme) and 13/18 (violet energy).
- No text, no logos, no characters, no UI.

## Regeneration instructions (per island)

Use an image generator **that accepts the runtime island as a reference
image** (image-to-image or reference conditioning). Do not regenerate from
text alone: the result would drift from the approved identity.

1. Reference: `assets/art/worlds/world_NN.webp` (and this contact sheet for
   the shared base).
2. Prompt template:
   > Recreate this exact floating island at higher resolution, same
   > composition, same buildings and props, same colours, same camera
   > angle: {description}. White rim with a blue stripe and cyan lights,
   > rocky underside tapering to a point. Polished stylised 3D miniature,
   > soft studio lighting from the upper left. Transparent background, no
   > text, no shadow on the background, the whole island in frame with
   > a 4 % margin.
3. Output **1024×1024 or larger**, PNG with a true alpha channel (no baked
   background, no halo).

## Runtime export

- Master: 1024×1024 PNG, alpha, kept outside the bundle.
- Bundle: `assets/art/worlds/world_NN.webp`, **768×768**, WebP q 88 with
  alpha, subject fitted with a 2 % margin (`tool/art/cutout.py fit`).
- Decoding: keep `worldRasters` at 384 px for the map, picker and Home's
  distant island; load the 768 px file **only** for the World Complete scene
  (two islands at a time, about 4.7 MB of textures), never all twenty.

## Acceptance criteria

- Side by side with the 384 px original at equal display size: the same
  island (layout, buildings, colours), visibly sharper, no new objects.
- Clean alpha: no fringe on dark or light backgrounds; no clipped parts.
- The rim, stripe and lights match the other islands.
- Reads at 96 px (world picker) as well as at 360 dp (World Complete).
- Recorded in `docs/ASSET_INVENTORY.md` with its source, prompt and the
  reference used.
