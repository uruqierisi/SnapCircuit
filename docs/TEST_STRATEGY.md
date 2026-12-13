# SNAP CIRCUIT — Test Strategy

_Source: GDD v1.0 §41–42. Commands: `AGENTS.md` §5._

## 1. Coverage targets

| Area | Target |
|---|---|
| Pure rules (`lib/game/{circuit,levels,generation,state,boosters,economy,progression}`) | ≥ 90 % lines, test-first |
| Everything else | ≥ 80 % lines |

## 2. Layers

| Layer | Tooling | Location | Notes |
|---|---|---|---|
| Unit (pure Dart) | `flutter_test` API, no widgets | `test/game/<module>/` | AAA structure, behaviour-named tests |
| Property / randomized | seeded `Random` loops | same | **Fixed seeds only.** A failure message prints the seed and case |
| Architecture guards | file scan | `test/architecture/` | pure modules must not import Flutter, Flame or dart:ui |
| Campaign validation | solver over every shipped level | `test/game/levels/` | blocks shipping invalid levels |
| Controllers | `ProviderContainer` + fakes (clock, storage, ads, RNG) | `test/features/` | |
| Widgets | `testWidgets` + `pumpFrames` (never `pumpAndSettle` with a GameWidget) | `test/features/`, `test/app/` | |
| Golden | bundled fonts loaded in tests, fixed surface size, light + dark | `test/golden/` | Changed goldens are reviewed visually before acceptance |
| Integration | `integration_test` on emulator-5554 | `integration_test/` | fresh install, tutorial, win/unlock, fail/life, retry, boosters, save/resume, offline, theme, dailies, fake ads |
| Manual | device/emulator | `docs/VISUAL_COMPARISON_REPORT.md` | visual quality, feel, audio. Automation alone is not enough |

## 3. Required property tests

- Four clockwise rotations restore the orientation. Masks always stay in 0–15 with the
  type's port count.
- Connectivity is symmetric: A connects to B ⇔ B connects to A.
- Analysis is deterministic and independent of terminal list order.
- Every campaign level has a verified solution. Locked tiles never change.
- Coins never go negative. Lives never exceed 5. A duplicate transaction id is a no-op.
- A replay never lowers best stars.

## 4. Determinism rules

Inject `Clock` and `Random`. Never read `DateTime.now()` or create an unseeded
`Random` in pure code. Tests never depend on the real time zone or on
network access.

## 5. Skipped tests

None. The U-4 test (`design_tokens_test.dart` › light › "idle conduits stand out
from tiles") was enabled in Phase 5 with its assertion unchanged (D-044).

## 6. Board, gameplay and device tests (Phase 5)

- `test/game/board/`: layout for every campaign level, `PowerView`, channel
  symbols, Flame board integration (tap → rotation, rapid taps, logic/visual sync,
  locked refusal, reduced motion, propagation, rebuild vs animate) and full-frame
  rendering in both themes.
- Phase 5.5 (D-055) replaced the Phase 5.1 screen tests with:
  - `test/features/gameplay/sig_gameplay_screen_test.dart` and
    `sig_production_test.dart`: win settled once, NEXT, skip, retry −1 life,
    pause costs, back, boosters inert, audio stop, reduced motion, sizes and
    a11y actions.
  - `test/game/board/sig_board_render_test.dart`: render coverage.
  - `test/design_lab/signature_theme_test.dart`: Signature contrast.
- `integration_test/phase5_5_*`: the 18-step journey, screens in light and
  dark, the showcase and profile timings. They use an isolated profile
  (`support/prod_support.dart`), plus `save_persistence_test`, all run with
  `flutter drive` (AGENTS.md). Never use
  `pumpAndSettle` while Flame is mounted.
