# Phase 18D Part 2 — Gameplay implementation gap audit

_2026-12-20. Brief §8. Each requirement was checked in the source and in
tests. Classes: **A** implemented and visually verified · **B**
implemented, needed improvement · **C** missing · **D** blocked.
"Visual evidence" names what was actually looked at: the 18D emulator
recordings (`build/evidence/phase18d/emulator/`), the Part 2 host
renders, and the OPPO performance scenes (gameplay, rapid, victory), which
ran on the phone without recording. The planned Part 2 OPPO recordings
are **DEFERRED BY OWNER**; nothing below claims them._

| # | Requirement | Class | Source | Tests | Visual evidence |
|---|---|---|---|---|---|
| 1 | Directional electrical propagation | A | `SigEnergy.update` (`lib/game/board/sig_energy.dart:81`) lights tiles in flow-depth order from the engine's `CircuitAnalysis`; each tile rises over `SigEnergy.rise` (0.12 s), staggered by `chainGap` | `test/game/board/sig_energy_chain_test.dart` | 18D emulator gameplay/rapid recordings; OPPO gameplay scene ran clean |
| 2 | Travelling energy pulses | A | `SigPulses.build` / `comet` (`lib/game/board/sig_pulses.dart`), drawn by `SigBoardPainter._travel`; legs only on single-channel powered tiles, from the port nearer the source | `test/design_lab/signature_motion_test.dart` (follows the engine on levels 1–100), `test/game/board/sig_pulses_topology_test.dart` | 18D emulator gameplay/rapid recordings; OPPO gameplay scene ran clean |
| 3 | T-junction branching | A | a tile with one input and two outputs gets one leg per output (`SigPulses.build`); junction spark and cue (`SigEnergy`, `SigCue.junction`) | topology test: 174 branch points on the solved boards of levels 1–300, none running upstream | 18D emulator gameplay/rapid recordings; OPPO gameplay scene ran clean |
| 4 | Four-way junction propagation | A | same rule; a cross with one input feeds three outputs | topology test (cross tiles included in the 174) | 18D emulator gameplay/rapid recordings; OPPO gameplay scene ran clean |
| 5 | Correct cycle handling | **B → fixed** | where two flows met on the far tile of a powered loop with nowhere further to go, both ports were inputs, no leg was built and the comets vanished at its edges. Now both run in to the middle of the track and meet there (`SigPulses.meeting`, commit `9820755`). Links between same-depth tiles never carry a pulse | topology test: no pulse runs upstream or along a loop-closing link; meeting legs found (powered loops are rare: 15 meeting tiles in 6,000 solved boards, levels 413, 945, …) | host render; loops do not occur in the recorded levels |
| 6 | Source activation effects | A | the source breathes (`SigDeviceKinds.source`, `pulse = 0.8 + 0.2 sin 3.6t`) with a glow and contact sparks | `test/game/board/sig_board_render_test.dart` (paints every device) | 18D emulator gameplay/rapid recordings; OPPO gameplay scene ran clean |
| 7 | Newly connected device feedback | A | device chain cues in flow order (`SigEnergy`, `chainCue`), activation animations from `deviceSince` (fan spin-up, robot wake), rising chain sounds (Phase 18D) | `sig_energy_chain_test.dart`, `test/game/board/sig_device_expansion_test.dart` | 18D emulator gameplay/rapid recordings; OPPO gameplay scene ran clean |
| 8 | Distinct powered / unpowered states | A | body crossfades to the channel face, lit track raster vs idle track (`SigBoardPainter._tile`); disconnected tiles fade with a flicker over `SigEnergy.fall` (0.22 s); idle devices drawn from a cached image, powered ones live | render test, `sig_board_raster_cache_test.dart` | 18D emulator gameplay/rapid recordings; OPPO gameplay scene ran clean |
| 9 | Magnetic tile rotation | A | `SigBoardPainter.remaining` (immediate start, overshoot, exact rest via `SigMotion.turnCurve`); lift and shadow (`SigFeel.shadow`, `liftAt`), snap flash on landing (`SigFeel.snap`) | `test/game/board/sig_feel_test.dart` | 18D emulator rapid-turn recording; OPPO rapid scene ran clean |
| 10 | Rapid repeated input | A | `SigBoardGame.show` carries the remaining angle of a turn still in flight into the next quarter turn, so taps queue without a jump; every tap is a counted move (rules unchanged) | `sig_feel_test.dart`, gameplay widget tests | 18D emulator rapid-turn recording; OPPO rapid scene ran clean |
| 11 | Booster activation | A | `SigGameplayBoosters.onBooster` (`lib/features/gameplay/sig_gameplay_boosters.dart:103`): armed state on the tool slot (raise, ring, burst), Undo, Hint guide ring and tap cue, Hammer targets, Free Turn, Shuffle | booster widget tests | 18D emulator booster recording |
| 12 | Life loss and retry feedback | A | `PlayStage.heartLoss` (`sig_gameplay_results.dart:31`) with the cracking heart in the HUD and `SigSound.heartLoss`; Out of Moves panel (`SigFailure`) with +5 moves and RETRY | failure and lives widget tests | 18D emulator Out of Moves and retry recordings |

## Changed in this phase

- **Cycle handling (5):** the only gap found. Fixed without touching
  rules or the engine; rendering still only reads `CircuitAnalysis`.
- The board's rendering cost was reduced (see
  `PHASE18D_PART2_PERFORMANCE.md`) without changing any of the
  behaviours above: the static-tile cache draws a changing tile (turning,
  pressed, lighting up, fading) live, so every animation in this table
  plays as before.

No requirement is classed C or D.
