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
| A | Baseline audit, before recordings, matrix, save compatibility, coin counter | done (56506f7; before clips in build/evidence/phase18f/before/video) |
| B | Electricity 2.0, rotation, propagation, junctions/loops, multi-device, living devices | implemented (25820a6, bc699e6); runtime review pending |
| C | Victory 2.0, signature achievements, failure/retry, reward presentation | in progress (8f69ed7, 59e094f); failure heart, Ohmi staging, variants pending |
| D | Overcharge, win streak, economy simulation, safeguards | rules + save v12 done; economy simulation and Home meter pending |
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

- Group A: coin counter fixed (56506f7); audit written; 11 before clips
  recorded with `build/qa_apk/qa_compare18f_before.apk` (worktree
  `../SnapCircuit_before18f` at 37641f6). The emulator GPU broke once
  under memory pressure (shader compile errors); a cold restart fixed it.
- Group B: connection tiers + travelling front + cancellation (25820a6);
  living devices (bc699e6). Note: 25820a6 alone does not compile (the
  painter uses device fields added in bc699e6); history is not rewritten.
- Groups C/D: signature moments, OVERCHARGE streak, save v12 (8f69ed7);
  victory banner, meter, no +0, NEXT live at once (59e094f). Full suite:
  1,753 passing before these two commits' last test additions.

## Next step

Group D economy simulation (tool/economy) and the decision on
`grantsEnabled`; Home OVERCHARGE meter; then Group C remainder (failure
heart animation, Ohmi staging, victory variants) and Group E.
