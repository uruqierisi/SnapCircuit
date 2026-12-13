# Campaign World Progression (Phase 16, D-070)

## 1. Structure

| Unit | Size | Count | Example |
|---|---|---|---|
| World | 500 levels | 20 | World 5: levels 2,001–2,500 |
| Sector (map zone) | 100 levels | 5 per world, 100 total | World 5 · Sector 2: levels 2,101–2,200 |
| Checkpoint | 10 levels | 10 per sector | Checkpoint 1: levels 2,101–2,110 |
| Segment (storage) | 100 levels | 100 | Same boundaries as sectors |

World names are the owner's list (`CampaignStructure.worldNames`). World
1 contains the original campaign: its first sector is the ten original
named sectors (Starter Grid, Relay Yard, …), shown exactly as before.

## 2. Labels

`CampaignSectors.placeOf(level)` is the single label source:

- Levels 1–100: unchanged, e.g. "SECTOR 3 · COPPER FLATS".
- From level 101: "WORLD 5 · SECTOR 2 · CHECKPOINT 1".

The level sheet and the Home progress card use it. Map plates past level
100 read their checkpoint's range, e.g. "LEVELS 2101–2110".

## 3. Map navigation

- The map shows **one sector (100 levels) at a time**, so at most
  100 nodes are laid out. The 10,000 nodes are never built.
- The sector bar (shown once the campaign has more than one sector) gives
  previous and next sector and a world picker. The picker lists the 20
  worlds lazily, with completion and lock state per sector.
- The map opens on the player's current sector and scrolls to the
  current level. *Jump to current* appears when another sector is open.
- Only sectors the player has reached can be opened; locked sectors are
  shown in the picker as locked and do nothing on tap. Within the open
  sector, levels are playable only up to the unlocked level, as before.
  There is no bypass.
- Completed levels stay replayable from any sector.

## 4. Unlocking

Unchanged rule: completing level *n* unlocks *n + 1*. A save that
finished level 100 under the 100-level campaign continues at 101. On
load, the unlocked level advances past already-completed levels, and is
capped at the campaign length. Saves never skip levels.

## 5. Milestones and celebrations

Each milestone has a stable key, is shown once and is recorded in the
save's `celebrated` set:

| Milestone | Key | When |
|---|---|---|
| Device (original) | `device:<id>` | Unchanged |
| Sector, levels 1–100 | `sector:<n>` | Unchanged (10 sectors) |
| Campaign complete, 100 | `campaign` | Unchanged key |
| New sector past 100 | `zone:<n>` | Reaching each new 100-level sector |
| New world | `world:<n>` | Reaching each new 500-level world |
| Landmark | `landmark:<levels>` | 1,000 / 2,500 / 5,000 / 7,500 completed |
| Campaign complete | `campaign:10000` | All 10,000 completed |

A world unlock replaces that boundary's sector milestone, so one
boundary never shows two popups. An existing player who completed the
original campaign sees exactly one new card after the update (sector 2
open, `zone:1`). Nothing earlier replays, and milestones pay no coins.

## 6. Home lab and emblems

The home lab charges per **world**: the reactor, rings and city lights
reflect the current world's completion, so it keeps changing over 10,000
levels. The device cabinets stay lit.

Emblems (`lib/game/progression/emblems.dart`) are a cosmetic track
derived from progress: one per completed world (20) and one per landmark
(4). They are not stored, cannot be bought and have no gameplay effect.
The profile shows the earned count once the campaign is longer than 100
levels.
