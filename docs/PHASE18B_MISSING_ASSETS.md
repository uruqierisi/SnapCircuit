# SNAP CIRCUIT — Phase 18B missing artwork and audio

_2026-12-19 · branch `feature/phase-18-premium-quality`_

This lists what Phase 18B could not finish without new assets. No part of
the game hides a missing asset behind a placeholder: where an asset is
missing, the current shipped art or a code-drawn effect stays in place,
and this document says what would replace it.

Six images were generated in this phase within the owner's included Figma
AI credits (no credits bought): crate layers ×3, spin rotor, spin parts,
achievement sheet. Prompts and node ids are in
`tool/art/phase18_manifest.json`, processing steps in
`docs/ASSET_INVENTORY.md` (Phase 18B section).

## Shared style block (append to every art prompt)

> Original mobile game asset for SNAP CIRCUIT, an electrical circuit
> puzzle game. Polished stylised 3D render, soft studio lighting from the
> upper left, glossy ceramic white and deep cobalt blue with brushed gold
> trim and cyan energy glow, clean readable silhouette at 64 px, no text,
> no logos, no characters from other games, isolated on a pure white
> background, no floor shadow, square canvas.

"No floor shadow" matters: generated shadows were lit white and had to be
removed (`tool/art/darken_shadow.py`).

## Artwork

| # | Asset | Where it goes | Why it is needed | Size | Prompt (plus the style block) |
|---|---|---|---|---|---|
| A1 | Ohmi poses: curious, anticipating, excited, proud, concerned, encouraging | Spin (anticipating → excited), crates (curious → proud), store purchase (excited), Out of Moves (concerned → encouraging), Journey Claim All (proud) | Ohmi has four poses (idle, cheer, worried, point); the brief's personality beats need six more. Generating them needs the approved Ohmi as an image reference so the character stays identical; text-only prompts drifted in Phase 18 | 640² each, same framing and scale as `assets/art/mascot/idle.webp` | "The same small white-and-cobalt robot mascot as the reference image, identical proportions, head, antenna and colours, full body, [pose]: curious = head tilted, one hand at chin; anticipating = crouched, fists clenched, leaning forward; excited = jumping, both arms up, sparks around; proud = standing tall, hands on hips; concerned = hands together, shoulders raised; encouraging = thumbs up, leaning in. Face area left blank (eyes are drawn in code)." |
| A2 | World islands at 768 px (20) | World unlock celebration, world picker | A world unlock draws the island ≈620 physical px wide; the 384 px source is upscaled ≈1.6× even at full decode (D-082) | 768², same composition as each `world_NN.webp` | Regenerate each island from its own current file as the image reference: "Same floating island as the reference, identical layout and landmarks, higher detail, crisp edges." |
| A3 | Store workshop backdrop | Behind the Energy Store list | The store is a plain list on the app background; the brief asks for a premium shop space | 1080×1920, portrait, low-detail edges for text overlays | "A cosy electrical workshop interior seen from the front, shelves with glowing energy cells and tools, warm lamps, deep navy walls, blurred depth, calm centre area left empty for UI." |
| A4 | Product pedestal | Under each product in the store list and the confirmation panel | The pedestal is a code-drawn radial glow today | 512×256 | "A round low display pedestal of white ceramic with a gold rim and a cyan glowing top ring, seen slightly from above, empty." |
| A5 | Medal frames: bronze, silver, gold, locked | Profile achievement medals | Tiers are painted rings in code; illustrated frames would carry the emblem art better | 384² each | "A round award medal frame with a hollow centre, [bronze / polished silver / rich gold / dull grey metal], raised rim with rivets, a small ribbon tab at the bottom." |
| A6 | Journey path pieces: power line segment, terminal node (locked, reached, claimed), major-reward pylon | Journey Rewards screen | The Claim All reveal is redesigned; the track itself still uses Phase 17 code-drawn nodes | 256² tiles | "A short straight segment of thick insulated power cable with gold couplers, top-down three-quarter view" / "A round electrical terminal node, [dark and unlit / glowing cyan / gold and complete]" / "A tall slim energy pylon with a glowing gold crown." |
| A7 | Unlock badges: new device, sector complete | Device and sector celebrations | They reuse device art and the sector network painter; a dedicated badge would distinguish them | 384² | "A shield-shaped badge with a lightning plug icon, gold and cobalt" / "A hexagonal circuit badge with three lit nodes, gold and cyan." |

## Audio

All current sounds are original syntheses (`tool/audio/generate_sfx.py`,
`generate_sfx_18b.py`). The following moments still borrow a generic cue
and can be synthesised the same way (no samples, no AI audio):

| # | Moment | Uses now | Wanted | Synthesis sketch |
|---|---|---|---|---|
| S1 | Not enough coins (store panel) | `ui` | A soft, non-punishing "short" cue | Two descending muted plucks (E5 → C5), low-passed at 2 kHz, quiet family |
| S2 | Life restored (refill, regeneration complete) | `coin` | A warm heart chime distinct from coins | Major third swell (A4 + C#5) with slow attack and a small room |
| S3 | Device unlock | `device_on` + `star` | A short signature stinger | Rising fifth arpeggio into a held chord, 0.9 s, bright |
| S4 | Sector complete | `victory` | Smaller than victory | Three-note rising figure with a single bell |
| S5 | World unlock | `victory` | Largest stinger | Victory chord plus sub swell and shimmer tail, 1.6 s |
| S6 | Spin idle hum (optional loop) | none | Low reactor hum while the sheet is open | 55 Hz + 110 Hz sines with slow tremolo, very quiet, seamless 4 s loop |

Haptics for all Phase 18B sounds are mapped in `SigSound.haptic`; their
feel needs a physical phone (not used in this phase).
