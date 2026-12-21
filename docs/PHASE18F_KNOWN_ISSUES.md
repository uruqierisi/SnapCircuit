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

## Ohmi poses (F-12)

- Ohmi uses the four approved poses (idle, cheer, worried, point) with
  drawn, expressive eyes and the antenna. No new pose art was generated:
  no reference-conditioned generator that preserves the approved
  character exactly was available. Missing poses for a fuller version:
  a "thinking" (hand on chin) and a "relieved" (exhale) pose.
- On large boards on short phones there is no free band under the board,
  so Ohmi is not shown during play there (it still appears in the
  victory and failure panels).

## Ohmi beside the board can sit close to a bottom-left device (cosmetic)

Host renders at 360×740 (`contact_sheets/hud_l12_scale1.3.png`): Ohmi stands
in the band under the board assembly, 6 dp clear of it, so a source device
at the bottom-left edge reads crowded next to Ohmi. Nothing overlaps and the
board stays fully tappable. A placement that avoids occupied columns is a
possible later refinement.

## Host-test campaign has 100 levels

`test/helpers/pump_app.dart` loads only `campaign_v1.json` (levels 1–100), so
host renders requested at levels 120/420 opened level 100 (8×8, the densest
board there). Not a game defect: the app loads the full campaign.

## Reward screens outside the victory not re-reviewed in 18F

Phase 18F changed only the victory's reward presentation (coin counter,
no +0, moment plate). Journey, Power Spin, Energy Crates, Store, POWER
CHARGE and the Sector/World celebrations are unchanged from 18D/18E and were
not given a new visual pass; REWARD-001/002 stay IMPLEMENTED, not verified.
