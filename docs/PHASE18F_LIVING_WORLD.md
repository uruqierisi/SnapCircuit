# Phase 18F — Living World (brief §12)

Commits: `1db0ac7` (island powered object by object), `f156d16` (Home at
320×568), `4677009` (milestone victories), `0265d45`/`f230bf4`
(performance). Decisions F-10, F-11, F-17. Runtime:
`build/evidence/phase18f/after*/video/cmp_home_{1,4,11,31}_*.mp4`,
`showcase*/video/sc_world_*.mp4`; sheets `contact_sheets/ba_cmp_home_*`,
`island_power_sheet` (build/phase18f/work).

## Model (pure Dart, no save change)

`WorldPower` (`lib/game/progression/world_power.dart`) is derived from the
levels cleared in the current world (`ProgressView.completedIn`), 500 levels
per world. Nothing is stored, so old saves, the private reset (which keeps
paid rewards but clears stars) and new players all get a consistent world:
a reset player relights it by replaying, which pays nothing twice.

| Cleared | Object powered | Victory title |
|---|---|---|
| 1 | plaza emblem and its trace | FIRST CIRCUIT LIVE! |
| 3 | front plaza lamps | PLAZA LIGHTS ON! |
| 5 | reactor coil | REACTOR ONLINE! |
| 10 | district traces and back lamps | DISTRICT ONLINE! |
| 15 | west rim lights | MACHINERY ONLINE! |
| 20 | the whole rim | POWER RESTORED! |
| 30 | beacon | BEACON ONLINE! |
| 50 | back pads | HALF THE SECTOR POWERED! |
| 75 | front pads | SECTOR ALMOST FULL! |
| 100 | waterfalls | SECTOR RESTORED! |
| 200 / 300 / 400 | sector 2 / 3 / 4 landmark on the world island | SECTOR n RESTORED! |
| 500 | sector 5 landmark | WORLD RESTORED! |

## Presentation

- **Home island.** `IslandShadePainter` dims the painted lights of objects
  without power (`ArtTones.unlit`, static, repaints only when power
  changes). `IslandPowerPainter` adds energy to the powered ones: emblem
  glow, traces with a travelling spark to the lamps, pad borders, a glow
  running down the waterfalls. The existing effects (beacon, coil, rim wave,
  night lamps) run only when their object is powered.
- **World island.** Five authored landmark spots per world
  (`WorldSpots.byWorld`, 20 × 5, checked on a contact sheet) light as
  sectors are restored.
- **Status line.** Under the sector bar on Home:
  `REACTOR ONLINE · 5 LEVELS TO DISTRICT ONLINE` (the next objective,
  exact).
- **Victory.** A first clear that reaches a milestone shows the object and
  its title with the next objective (`SigVictoryWorld`), plays
  `world_light` and uses the proud Ohmi variant. Replays never repeat it.

## Verification

- Tests: `world_power_test` (milestones, status, reachedSince),
  `island_power_test` (which object each part lights),
  `victory_moments_test` (level 5 shows REACTOR ONLINE! and
  "5 LEVELS TO DISTRICT ONLINE"; level 6 shows nothing), `home_budget_test`
  (status line at four sizes), `sig_hub_test` (reduced motion).
- Runtime: Home at levels 1, 4, 11 and 31 before/after; `sc_world`
  (level 5 victory, then the lit reactor at Home).

## Limits (see KNOWN_ISSUES)

- One shared Home island artwork for all 20 worlds; the per-world change is
  the landmark lights on each world's own art, not a redrawn island.
- Raster cost on Home is still above pre-18F on the emulator (F-17).
