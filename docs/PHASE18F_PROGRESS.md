# Phase 18F — Progress and checkpoint

Authoritative spec: `docs/PHASE18F_MASTER_BRIEF.md` (never edited).
Matrix: `docs/PHASE18F_REQUIREMENTS_MATRIX.md` (helper:
`python tool/qa/phase18f/matrix.py set <IDs> status=… files=… tests=…`).
Decisions: `docs/PHASE18F_DECISIONS.md`. Known issues:
`docs/PHASE18F_KNOWN_ISSUES.md`.

## Resume protocol (after compaction or restart)

1. Re-read the master brief, the matrix and this file.
2. `git status --short` and `git log --oneline -15`.
3. Continue from "Next step" below. Never redo completed work.

## Baseline (verified 2026-12-21)

- Branch `feature/phase-18-premium-quality`, start HEAD `37641f6`.
- Owner changes left alone: `android/app/build.gradle.kts` (label, unstaged),
  untracked `design-references/branding/intro-v2/`,
  `design-references/milestone-celebrations/`.
- 1,688 tests passing at `37641f6`; save v11; version 0.1.1 (code 2).
- Emulator: `Pixel_10_API_37`, serial `emulator-5554` only.

## Groups

| Group | Scope | State |
|---|---|---|
| A | Baseline audit, before recordings, matrix, save compatibility, coin counter | in progress |
| B | Electricity 2.0, rotation, propagation, junctions/loops, multi-device, living devices | not started |
| C | Victory 2.0, signature achievements, failure/retry, reward presentation | not started |
| D | Overcharge, win streak, economy simulation, safeguards | not started |
| E | Living World, architecture, Home, 20 worlds, early milestones | not started |
| F | Ohmi, animation, sound, adaptive music | not started |
| G | First 20 levels, fresh player, reset replay, HUD, accessibility | not started |
| H | Performance, regression, migration tests, runtime verification, visual refinement | not started |
| I | Continuous recording, showcase, before/after, review ZIP, APKs, final docs | not started |

## Log

- Matrix created (182 requirements). Evidence folders created under
  `build/evidence/phase18f/`.
- Coin rollback confirmed in the 18E footage:
  `build/evidence/phase18f/before/coin_l52_rollback_strip.png`.

## Next step

Fix the coin presentation (COIN-*), then write the game-feel audit.
