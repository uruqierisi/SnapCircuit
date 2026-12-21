# Phase 18F — Known issues and limitations

| # | Issue | Status | Notes |
|---|---|---|---|
| K-01 | Victory coin counter showed the reward, rolled back, then counted up again (level 52, 18E showcase 08:10-08:15). | fixed | `BalanceHold`; regression test fails on the old code. Emulator after-evidence pending. |

## Living World art scope (F-10)

- The Home island is one shared artwork for all 20 worlds; its object
  overlays are authored once (measured on `island.webp`). Each world's
  own art (`assets/art/worlds/world_NN.webp`, 384 px) gets five authored
  landmark lights, one per restored sector. They are glows over the
  existing art, not new illustrations of each world being rebuilt.
- Outstanding art requirement for a fuller version: a powered and an
  unpowered variant (or masks) of each world's island at Home size.
