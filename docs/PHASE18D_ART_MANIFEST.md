# Phase 18D — Art manifest

What Phase 18D did with artwork, and what is left for reference-based
generation. **No image-generation credits were spent in Phase 18D.**

## Changed production art

| Asset | Change | How |
|---|---|---|
| `assets/art/rewards/ribbon.webp`, `ribbon_hard.webp`, `ribbon_super.webp` | Left swallowtail restored. The approved sheet had cut it with a straight vertical edge (x = 10 of 512, visible on Journey Claim All and every victory ribbon). | `tool/art/repair_ribbon_tail.py`: the ribbon's own right tail, mirrored and aligned (best alpha match at dx −21, dy −1), cross-faded at a seam inside the tail; the canvas widened by 20 px each side and scaled back to 512 px. Cloth, trim, band and title area unchanged. Originals kept in Git history and `build/art18d/ribbon_src/`. |

No other production image changed. No art was upscaled.

## New runtime presentation built from existing art

| Scene | Art reused |
|---|---|
| Sector Complete (full screen) | the world's island (`worldRasters`), the sector's milestone device (`deviceRasters`), Ohmi poses; modules, rail, lock and burst are drawn |
| World Complete / Campaign Complete | completed and next world islands, the gold lightning trophy (`trophy.webp`), Ohmi; the lighting mask, rays and link are drawn on the real pixels |
| Ohmi sleepy and encouraging | drawn faces on the approved `idle` / `worried` poses |

The generated world trophy and sector gate from Phase 18C Part 2 (removed
from the bundle in `ac1a278`) were compared again side by side. The world
trophy is almost the same gold lightning cup as the bundled `trophy.webp`
(no name plate), so it adds nothing; the sector gate is a blue portal that
would compete with the glowing modules on the island. Neither improves the
scenes, so neither returns.

## Packages prepared for the owner

| Package | Content |
|---|---|
| `design-references/phase18d/ohmi/` | the four approved poses, contact sheet, every runtime expression, rejected text-only attempts, measured proportions, the 12 requested poses with angle, description, runtime stand-in and consuming scenes, a reference-only prompt template, export and integration rules |
| `design-references/phase18d/world-islands/` | contact sheet of the 20 runtime islands, native master sizes (400–495 px; no 768 px source exists), dominant colours and a description per island, the shared base identity, a reference-only prompt template, the 768 px export and on-demand decoding plan, acceptance criteria |

## Blocked

- **Ohmi poses (12)** and **768 px islands (20)**: they need a generator
  that accepts the approved art as a reference image. The project's Figma
  generation accepts text only, and text-only Ohmi attempts drifted
  off-model in Phase 18C.
