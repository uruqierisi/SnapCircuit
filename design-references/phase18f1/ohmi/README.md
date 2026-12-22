# Phase 18F.1 — Ohmi art handoff (§10.4)

A clean reference package for whoever produces Ohmi's future poses.
**No new Ohmi body art was generated in Phase 18F.1.** The only image tool
available to this project cannot take the approved art as a reference
image, and text-only results drifted off-model in Phase 18C (see
`design-references/phase18d/ohmi/REJECTED_text_only_attempts.jpg`). New
reactions in 18F.1 (for example *relieved* after a CLUTCH win) are drawn
expressions on the four approved poses, not new illustrations.

This package extends `design-references/phase18d/ohmi/MANIFEST.md`, which
holds the full measured identity and the twelve-pose list from Phase 18D.

## Files

| File | What |
|---|---|
| `approved_poses/{idle,cheer,worried,point}.webp` | The approved, shipped poses: unchanged copies of `assets/art/mascot/` (640 × 640, transparent, blank visor) |
| `colour_reference.png` | Swatches measured on `idle.webp` (median of each material) |
| `runtime/expressions_18f1_relieved.png` | The new *relieved* face on every pose, next to *proud* (host render) |
| `runtime/victory_placement_*.jpg` | How the victory places Ohmi at 320, 360, 390 and 412 dp (host renders of the real game) |

## Colours (measured)

| Material | Hex |
|---|---|
| White ceramic shell | `#ECEAEB` |
| Royal-blue glossy panels | `#104BBB` |
| Navy visor (blank, glossy) | `#000C2F` |
| Gold trim lines and rings | `#BA8538` |
| Cyan glow (antenna tip, chest light, base glow; eyes are drawn in this cyan) | `#4EF3FE` |

## Proportions

As measured in Phase 18D on the 640 px canvas: total height 614 px;
antenna about 11 %; head with ear pods about 34 % (head : height ≈
1 : 2.9); torso and arms about 34 %; hover base about 16 %. Head width ≈
1.6 × chest width. Opaque box of the cheering pose: 422 × 613 px (the
victory layout relies on a visible width of about 0.66 × height).

## Required poses (Phase 18F.1 list)

Each is a new full-body illustration on a 640 × 640 transparent canvas,
blank visor, matching the approved poses exactly in identity.

| # | Pose | Description | Played today by | Where it will be used |
|---|---|---|---|---|
| 1 | Thinking | Three-quarter view facing right, one hand under the visor's chin, the other arm across the torso, head tilted 8° | idle + thinking face | Gameplay after 8 s still; Power Spin used |
| 2 | Relieved | Front view, one hand wiping the side of the visor, shoulders dropped in relief, base glow steady | cheer/worried + relieved face and sweat drop | CLUTCH victory |
| 3 | Celebrating | Front view, both arms up and spread, leaning back slightly, base glow brighter | cheer + star eyes | Victory, crate surge, World Complete |
| 4 | Waving | Front view, right arm raised waving, left arm relaxed | idle | Home greeting, first session |
| 5 | Pointing | Three-quarter view, arm extended toward the upper right (toward the board) | point (approved) — a cleaner, more readable version | Tutorial hints, Hint booster |
| 6 | Concerned | Front view, hands clasped at the chest, head tilted down 5° | worried (approved) | Low moves, Out of Moves |
| 7 | Sleeping | Head bowed onto the chest, arms folded, base glow dimmed, slightly lower hover | idle + sleepy face and "z"s | Home after 45 s idle |
| 8 | Surprised | Front view, both hands raised at shoulder height, palms out, body pulled back 5° | idle/point + surprised face | Last-move win in play, discoveries |
| 9 | Charging | Front view, arms bent with fists at the chest, energy arcs around the base, chest light brighter | cheer + energized look | OVERCHARGE streak stage 3–5, POWER CHARGE |

## Usage and display sizes (dp)

| Surface | Size | Notes |
|---|---|---|
| Victory, full body | 80–104 tall | Beside the stars, in front of the panel, when the band beside the ribbon fits (390 dp and up) |
| Victory, portrait badge | 36–60 diameter | Head and shoulders framed in a ring on the panel rim (narrow phones) |
| Gameplay companion | 52–84 tall | Free band under the board, away from bottom devices; hidden when no whole Ohmi fits |
| Out of Moves panel | about 63 tall | In the panel header |
| Home island | 30 % of the island width | Decoded at 384 px |
| Celebrations and machines | up to about 150 tall | Decoded at 384 px |

Deliver at 640 × 640 or larger (the app decodes at 384 px wide).

## Generation prompt (reference-conditioned only)

Use a generator that accepts `approved_poses/idle.webp` **and** the
closest approved pose as reference images:

> The same character as the reference images, exactly: white ceramic robot
> (#ECEAEB) with glossy royal-blue panels (#104BBB), thin gold trim lines
> and gold rings on the ear pods and wrists (#BA8538), a large dark navy
> glossy visor (#000C2F) with **no face drawn on it**, a thin antenna with a
> glowing cyan ball (#4EF3FE), a round cyan chest light, no legs, a rounded
> lower body hovering over a gold-rimmed blue disc with a soft cyan glow.
> Keep the head about one third of the height and every colour. Pose:
> **{description from the table}**. Polished stylised 3D, soft studio light
> from the upper left, gentle rim light, no outline. Full body in frame,
> centred, 4 % margin. Transparent background, no floor shadow, no text.

## Transparency requirements

- True alpha (PNG or WebP with alpha), no baked white or checkerboard
  background, no halo of the generator's background colour.
- No floor shadow (the app draws its own glow).
- Visor left blank and glossy: the app draws the eyes, brows and mouth.
  For each pose, state the visor rectangle as fractions of the canvas.

## Acceptance criteria

1. Side by side with `approved_poses/idle.webp` at the same height, an
   unfamiliar viewer identifies it as the same character.
2. Head ratio within ±5 % of 1 : 2.9; every colour within ΔE ≈ 5 of the
   swatches; antenna, ear pods, chest light and hover base present.
3. Blank visor; clean alpha edges at 2× zoom; no shadow; full body inside
   the canvas with a margin.
4. Reads clearly at 52 dp (the smallest gameplay size) and inside a
   36 dp portrait badge.
5. Original artwork only: no reference game assets in the inputs, every
   generation recorded in `tool/art/phase18_manifest.json` and
   `docs/ASSET_INVENTORY.md` before use.
