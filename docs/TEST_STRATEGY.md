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

## 7. 10,000-level campaign (Phase 16, D-070)

| Concern | Test |
|---|---|
| Exactly 10,000 unique sequential ids; levels 1–100 byte-identical (FNV-1a fingerprint) | `test/game/levels/campaign_10000_assets_test.dart` |
| Structure, ids, segments, fingerprint, generator profile | `test/game/levels/campaign_v2_test.dart` |
| Lazy loading, LRU and pinning | `test/services/campaign_loader_test.dart` |
| 100→101, no skipping, attempt past 100 survives restart | `test/services/campaign_10000_save_test.dart` |
| Milestone keys, once only, no retroactive replay | `test/game/milestones/milestones_10000_test.dart` |
| Map virtualization, sector bar, world picker, locks | `test/features/progression/map_10000_test.dart` |
| All boosters on levels 100, 101, 150, 500, 501, 999, 1000, 2500, 5000, 7500, 9999, 10000 | `test/game/boosters/boosters_10000_test.dart` |
| Emblems | `test/game/progression/emblems_test.dart` |
| Every level re-validated independently; duplicates across all 10,000 | `dart run tool/validate_campaign_v2.dart --all` |
| Determinism | `dart run tool/generate_campaign_v2.dart --check a-b` |
| On device: 100→101 and advanced levels won by real taps | `integration_test/phase16_campaign_test.dart` |

## 8. Phase 17 (D-072)

| Concern | Test |
|---|---|
| Device unlock levels, board variant pool, levels ≤ 250 unchanged | `test/game/phase17/device_unlocks_test.dart` |
| 20 devices draw every state | `test/game/board/sig_device_expansion_test.dart` |
| Journey nodes, totals, claim once, no retroactive rewards | `test/game/phase17/journey_rewards_test.dart` |
| Spin odds, one spin a day, clock rollback, lives-full fallback, crate | `test/game/phase17/power_spin_test.dart` |
| Save v9 migration and fixture round trip | `test/game/phase17/save_v9_test.dart`, `test/game/save/*` |
| Prestige rule; victory overlay timing | `test/game/phase17/level_prestige_test.dart` |
| Power Deal schedule; card, TEST STORE label, delivery, no double listing | `test/game/phase17/power_deals_test.dart`, `test/features/purchases/purchase_flow_test.dart` |
| Device voices exist for every expansion device | `test/game/phase17/device_voices_test.dart` |
| Journey claim all, spin saved before animation, skip, album NEW | `test/features/phase17/*` |
| Difficulty audit tool | `test/tool/difficulty_audit_test.dart` |
| Looks catalog, buy once, locked/unaffordable, equip/unequip, JSON | `test/game/phase17/cosmetics_test.dart` |
| Every board × world × palette combination passes contrast (both themes) | `test/app/theme/cosmetic_looks_test.dart` |
| Looks shop flow: confirm, pay once, celebrate, equip, unequip | `test/features/cosmetics/looks_shop_test.dart` |
| Save v10 migration, fixture round trip, invalid cosmetics rejected | `test/game/save/*`, `test/fixtures/saves/v10_cosmetics_mid_attempt.json` |
| Achievements derived from the save | `test/game/phase17/achievements_test.dart` |
| P9: corrected cost, proof, budget, stars; old attempt keeps its budget | `test/game/levels/p9_budget_corrections_test.dart` (plus the validator's independent re-proof) |
| Board feel bounded and deterministic; rolling counter; crate burst once | `test/game/board/sig_feel_test.dart`, `test/shared/sig_reward_flight_test.dart`, `test/features/events/sig_crate_sheet_test.dart` |
| On device (isolated profile) | `integration_test/phase17_showcase_test.dart`, `integration_test/phase17_looks_test.dart` |
