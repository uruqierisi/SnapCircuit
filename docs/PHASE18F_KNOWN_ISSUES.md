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

## Emulator GPU fails under memory pressure (environment)

Three times in this phase the emulator's OpenGL ES translation stopped
providing textures ("Requested texture size (1, 1) exceeds maximum
supported size of (0, 0)") and the app's raster thread then crashed
(SIGSEGV), or scenes did not start. A cold boot fixed it each time. Footage
from such a session is discarded (`sc_discovery` first take, the
`cmp_home_31`/`cmp_home_11 light` attempts of the final run). Not seen in
host tests; nothing points to the game (the same APK runs cleanly after the
restart).

## Emulator frame times are host-dependent

Emulator frame times rise sharply when the host is busy (analysis or tests
running alongside a recording). Clips recorded while host work ran are kept
as footage but not used for frame statistics; performance comparisons use
only runs recorded back to back on an idle host (see PERFORMANCE). No phone
frame rate is claimed.

## Automatic quality on slow hardware (F-19)

On the emulator most frames exceed 25 ms, so the governor usually runs in
`reduced` (ambient decoration off) there. Whether a phone like the OPPO A72
keeps full decoration is unknown until it is tested (DEVICE_CHECKLIST §7).
The thresholds are provisional.

## Ohmi in the victory keeps the Phase 18B staging

Ohmi still stands behind the victory panel's top-left edge, so mostly the
head and shoulders show. 18F added reactions (an emote per achievement,
a halo in its accent, a higher hop for harder wins), not a new staging.
A full-body Ohmi in front of the panel does not fit: the free space beside
the ribbon is 55–80 dp at 360–412 dp widths, and above the panel is the
lifted board, which 18B keeps clear. A dedicated staging (e.g. a smaller
full-body pose on the panel's left, with the ribbon narrowed) needs a
design pass.
