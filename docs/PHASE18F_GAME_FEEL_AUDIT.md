# Phase 18F — Game feel audit

Baseline: commit `37641f6` (Phase 18E, b03d404 code + docs). Sources:

- the 18E runtime showcase (`build/evidence/phase18e/showcase/`, emulator,
  46 clips, contact sheets inspected: Home, map, levels 12–501, 52, 72/73,
  break/restore, victories, Out of Moves, boosters, rewards, milestones);
- the code that produces those frames (`lib/game/board/`,
  `lib/features/gameplay/`, `lib/shared/signature/`,
  `lib/services/audio/`).

Physical-device impressions come from the owner's report (OPPO A72). No
new physical measurements were taken.

## What already works (keep)

- **Correct physics of light.** Energy is derived only from the engine's
  `CircuitAnalysis`. Each tile lights `perTile` = 55 ms per flow-depth
  step from the new connection, and loops meet in the middle
  (`SigEnergy`, `SigPulses`). Disconnection fades over 0.22 s with up to
  three discharge sparks.
- Eight identities each have their own pulse motion (`SigEnergyMotion`) and
  connection voice (`connect_*.wav`).
- Press feedback is immediate. Rapid taps carry the remaining angle into
  the next turn (`SigBoardGame.show`), so the drawing always lands on the
  engine state.
- Static board raster caching, `SigStill` and voice caps are in place.

## Problems, by impact on "one more level"

| # | Area | Finding (evidence) | Action |
|---|---|---|---|
| 1 | **Coin counter (P0)** | Level 52: 1540 → 1580 → 1540 → 1580 (frames 08:10–08:15). **Root cause:** `controller.settle()` saves the reward at once. While the board celebrates (`PlayStage.settling`, `victory == null`) the HUD drew `wallet.balance` (already 1580). When the panel arrived, it drew `balance − coins in flight` (1540) and counted back up. | `BalanceHold` holds the pre-win number until the coins fly, then rises monotonically. **Fixed (COIN-*).** |
| 2 | Devices | Devices are 0.6 × tile, clamped to 32–54 dp; on side-seated 5×5/6×6 boards they render around 30 dp. They read as icons, not destinations (contact sheets 16, 18, 21). Activation is a glow plus a per-kind loop, and power-down is just the fade. | Bigger responsive devices; per-device power-up and power-down personalities (Group B). |
| 3 | Rotation | 190 ms turn, above the 120–180 ms target. The snap sound fires at 0.8 × turn and the landing flash takes 160 ms. Fine, but soft; no compression or settle beat. | ~150 ms turn, press compression, magnetic snap, small settle (Group B). |
| 4 | Connection tiers | Every connection sounds and looks the same except for device chain notes. There is no notion of a long run, a multi-device "surge" or a final completion beyond the victory sweep. | Explicit Tier 1–4 classification from the analysis diff (Group B). |
| 5 | Dead time | Last tap → victory panel ≈ settle wait + 0.15 s + 0.48 s celebrate before the 2.4 s sequence. NEXT appears at 82 % (≈ 2.0 s). A tap during the sequence only skips: NEXT needs a second tap. | Shorter Normal sequence; NEXT usable as soon as it shows (Group C). |
| 6 | Victory sameness | Every win uses the same composition with prestige colours. Nothing reflects *how* the level was solved (clean, clutch, surge, efficient). | Signature moments with priority; variants (Group C). |
| 7 | Ohmi in victory | Only a cropped head peeks over the panel's left edge (contact sheets 16, 18). | Re-stage Ohmi beside the ribbon with reactions (Groups C/F). |
| 8 | Zero-coin replays | A replay paid earlier still shows the coin row (+0 path hidden only by `reward > 0` on sound). After the private reset the owner replays hundreds of paid levels. | Replace the coin row with completion, efficiency and personal best (VIC-014). |
| 9 | Short-term goal | Between Journey nodes (every 10 levels) nothing short-term pulls the player on. | OVERCHARGE win streak (Group D). |
| 10 | World progress | The Home island changes art per world/sector, but nothing lights up level by level; the first visible change is the sector at level 100. | Living World milestones from level 1 (Group E). |
| 11 | Empty space | On tall phones ~70–90 dp of empty space sits above the board and below the goals strip. The board is bottom-anchored (`boardAlign`). | Rebalance with bigger devices and composition (Group G). |
| 12 | Sound | 17 core SFX are single samples (`tap`, `rotate`, `snap` repeat identically hundreds of times per session). One music loop (`lab_loop.ogg`) plays everywhere. | Variations, layered music states (Group F). |
| 13 | Failure | Out of Moves is clear and prices come from `EconomyConfig`. The heart crack takes 0.9 s; Ohmi does not react. | Ohmi reaction, tighter heart sequence (Group C). |
| 14 | First session | Levels 1–20 are Blue/Orange only (`SigLevelEnergy`). Plasma Green at 21 has no build-up or preview. | Identity preview, early milestones (Group G). |

## Timings measured from code

| Moment | Before 18F |
|---|---|
| Press response | immediate (touch-down), 90 ms sink |
| Quarter turn | 190 ms |
| Snap sound | 152 ms after the tap |
| Energy front | 55 ms per tile of flow depth |
| Victory sequence | 2.4 s (+0.15 s +0.48 s lead-in) |
| NEXT available | 82 % of the sequence |
| Coin flight | 50–80 % of the sequence |
