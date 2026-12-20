# Phase 18D — Visual audit

_2026-12-20. Evidence types: **EMULATOR RUNTIME** (scrcpy recordings
and adb screencaps of the profile scenes APK,
`build/evidence/phase18d/emulator/`) and **HOST TEST** (widget-test
renders, `build/evidence/phase18d/host/`). No physical-device evidence
exists for 18D. **CONCEPT ART** is only in `design-references/phase18d/`
and is not shipped._

| Area (brief §) | What changed in 18D | Evidence | Verdict |
|---|---|---|---|
| Rotation and game feel (§6) | Unchanged: 190 ms turn with a magnetic overshoot (`SigMotion.turnCurve`), within the 120–200 ms target. New: devices lit by one move answer with rising notes at least 90 ms apart; the moves counter rolls a ring at 3, 2, 1 with a soft cue, and the last move breathes gently instead of pulsing hard. | `sector_*`, `failure_moves_*`, `rapid_*`; `sig_energy_chain_test.dart` | done |
| Ohmi (§7) | Sleepy on Home after 45 s idle (a tap startles it awake), encouraging wink on Out of Moves until a heart is spent, slow sway, occasional double blink. Faces are drawn on the four approved poses. | `home_*`, `failure_*`; `75_ohmi/acts.png` (13 acts) | done; 12 new body poses blocked (art manifest) |
| Sector Complete (§8) | New full-screen sequence after the owner's sketch: five sector modules on a rail over the world's island, completed ones power up, the gate locks with a burst, the next module opens on its milestone device, ENTER SECTOR n. | `sector_dark/light.mp4`; `70_milestones/` | done |
| World Complete (§9) | New full-screen sequence: a feathered light spreads over the real island art, the trophy crest lands, the next island glides in unpowered over a dashed link, ENTER WORLD n. The campaign finale has no next island (CONTINUE). Nothing is awarded by the scene; progression is committed once by the existing rules. | `world_dark/light.mp4`; `sig_milestone_scene_test.dart` | done |
| 768 px islands (§10) | Not possible without new art: the largest existing island is 400–495 px (generated sheets), and nothing was upscaled. A full regeneration package was prepared. | `design-references/phase18d/world-islands/` | blocked (art) |
| Home and map (§11) | Map scene fixed to drag the map itself, toward earlier levels; recorded in both themes: drag to level 472, "↑ LEVEL 496" pill, return. | `map_dark/light.mp4` | done |
| Journey (§12) | The ribbon's left swallowtail was cut straight by the source art; restored from its mirrored right tail on all three ribbons. The regression case reads exactly: 26 rewards, levels 10–260, +360 coins, +1 Hammer, +2 Hints, +1 Undo, +1 Free Turn, 1500 → 1860. | `journey_dark/light.mp4` | done |
| Store (§13) | **Bug found and fixed on the emulator:** the NOT ENOUGH COINS sheet was capped at 9/16 of the screen by the default modal, so OK sat half under the gesture bar. Confirm sheets now size to their content (and scroll on very small screens). The PURCHASE SUCCESSFUL hold measures ≈1.46 s (target 1.4 s). Plurals: "3 × Undo", "Adds 3 Undos", "×1 Hammer", "×2 Hint" as designed. | `insufficient_*_before_fix.mp4` vs `insufficient_*.mp4`; `measure/store_hold.md`; `sig_confirm_sheet_route_test.dart` (33 cases) | done |
| Out of Moves (§14) | +5 MOVES charges exactly once (1500 → 1425 at price 75, unchanged through the second Out of Moves). | `measure/out_of_moves_charge.md` | verified |
| Power Spin (§15) | The missing close and info glyphs were a host-test problem only: the release APK's tree-shaken MaterialIcons font contains `0xf647` and `0xf815` (checked with fontTools). Host renders now load the real icon font. | `08_spin/gen_*.png`; `spin_*.mp4` | resolved (host) |
| Energy Crate (§16) | No change in 18D; recorded in both themes. | `crate_*.mp4` | unchanged |
| Discovery Lab (§17) | No change in 18D; recorded in both themes. | `device_sector_*.mp4` | unchanged |
| Victory (§18) | Ribbon tail restored (above); victory layout unchanged. | `sector_*`, `world_*` (Super Hard victory) | partial |
| Light Mode (§19) | Cooler blue-tinted backdrop (gradient `#EEF3FA`–`#D7E2F3`, was the grey `#F3F5F9`–`#E1E6EF`) and a stronger board glow, so light boards no longer sit on flat grey. The full-screen stages (Spin, Crate, Workshop, Sector/World Complete) stay dark in both themes, as in 18C, so their light effects read; Light Mode reaches them through the hub and HUD. | `home_light`, `boosters_light`, `*_light.mp4` | done; stage choice for owner review |
| Sound (§20) | Six original sounds (device chain ×2, low moves, last move, sector, world); snap and junction ticks softened (5 kHz low-pass; energy above 4 kHz 30 % → 9 % and 54 % → 30 %). Mix tiers consistent (UI ≈ −26 dB, gameplay ≈ −18 to −21 dB, milestones ≈ −13 dB). Physical playback not checked (no phone). | `tool/audio/generate_sfx_18d.py` | done; phone check pending |
| Responsive (§22) | Milestone scenes and confirm sheets tested at 320×568 to 412×923, text scale 1.0/1.3 (see device validation). | host tests | done (host) |

## Open for the owner

1. Physical review on the OPPO: everything above is emulator or host.
2. Whether the full-screen reward stages should also get a light variant
   in Light Mode (today they stay dark by design).
3. Ohmi's 12 poses and the 768 px islands need a generator that takes
   the approved art as a reference (packages in `design-references/phase18d/`).
