# Phase 18F — Known issues and limitations

| # | Issue | Status | Notes |
|---|---|---|---|
| K-01 | Victory coin counter showed the reward, rolled back, then counted up again (level 52, 18E showcase 08:10-08:15). | fixed | `BalanceHold`; regression test fails on the old code. Emulator evidence at 10 frames/s: `contact_sheets/coin_counter_before_after.png` (18E rolls back 1580 → 1540; 18F holds 1500, then only counts up). |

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

## Reward screens: one live gap left (Energy Crates)

Emulator pass with the QA build (`screenshots/rewards/`). Journey (single
claim, reveal, collect), Power Spin (spin, collect), POWER CHARGE
(simulated video, fill, coins), Store (confirm, purchase), Devices and
Looks were checked live. Short of coins and the Sector, World and Campaign
Complete scenes were checked as host renders in both themes
(`screenshots/rewards/host/`). They share the same conventions: item art
with quantity, a reveal with Ohmi, COLLECT, coins flying to the counter,
and both themes. One gap was found and fixed (F-21: the Journey counter
moved before the coins landed).

Energy Crates were not opened live. A crate needs event charge earned in
play, and the QA presets do not seed it. Crates use the same reward reveal
that was checked through Journey.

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

## Peak frame cost is higher in 18F (emulator A/B)

In the controlled A/B (PERFORMANCE §2), median frame times are
unchanged, but the slowest 10 % of frames cost more on 18F: 9–16 ms
more on Home and rotation, and up to 38 ms more on a three-network
level. Those frames come from the new feedback (travelling fronts,
device power-up, multi-device waves), which the quality governor
deliberately never removes. Phone impact is unknown: DEVICE_CHECKLIST §7.
If the phone shows stutter on multi-device moves, the next step is to
cap concurrent device power-up animations per frame.

## Recordings do not reach a real 30 fps (brief §23.4)

The final clips are encoded at 30 fps at 570×1280, but the emulator
renders and scrcpy captures fewer distinct frames. Measured with ffmpeg
`mpdecimate` per one-second window: the showcase peaks at 19 distinct
frames a second (busy-second median 9), and the fresh session peaks at 14.
No second reaches 25. The earlier 1080×2424 captures dropped more frames,
so the final set uses 1280 px. No frame was interpolated or duplicated to
fake a rate. Real 30/60 fps footage needs a phone capture, which this
phase forbids (DEVICE_CHECKLIST). Status: BLOCKED (REC-006).

## Independent review notes (LOW, no change made)

An independent code review of the economy, save, progression and QA diff
found no CRITICAL, HIGH or MEDIUM issue. Its three LOW notes:

- If OVERCHARGE grants are ever enabled, a privately reset player re-clears
  old levels as first clears and could earn grants again. The daily cap
  (2) bounds this. Re-check before turning `grantsEnabled` on (F-08).
- `lib/qa/qa_main.dart` shares `SharedPreferences` with the real app if
  someone builds it without `-P snapTestId=true`. Only settings, never
  the save. The documented build command always uses the flag.
- A thrown `Error` (not `Exception`) from `settle()` is not caught in
  `sig_gameplay_settle.dart`. This path is unchanged since before 18F.
