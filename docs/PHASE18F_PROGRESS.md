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
| A | Baseline audit, before recordings, matrix, save compatibility, coin counter | done (56506f7; 11 before clips) |
| B | Electricity 2.0, devices | implemented (25820a6, bc699e6); after clips recorded |
| C | Victory 2.0, moments, failure/retry, rewards | implemented (8f69ed7, 59e094f, 527d90c, f4d8566, 2a056af, 6ad04fb); runtime verified in after + showcase clips; REWARD review open |
| D | OVERCHARGE, economy, safeguards | done (8f69ed7, 16fdcc3, c28bc6a); grants stay disabled (F-08) |
| E | Living World | done (1db0ac7, f156d16, 4677009); runtime verified (cmp_home_*, sc_world) |
| F | Ohmi, sound, adaptive music | done (465a4fc, cc7d5f4, a851b89); audio audit doc and normalized copies open |
| G | First 20, fresh player, HUD, accessibility | done (39ca56b, f36b91b, 2af1795); CMP doc open |
| H | Performance, regression, migration, runtime | open |
| I | Recordings, APKs, docs, ZIP | in progress: after clips (11), showcase (3, discovery to re-record), fresh session recording |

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

- Groups E–F: Living World (island powered object by object, world landmarks,
  milestone victories), Ohmi beside the board, adaptive music layers,
  move-sound variants, streak/world chimes.
- Group I (part): after APK `build/qa_apk/qa_compare18f_after.apk` (a851b89),
  11 after clips, before/after sheets `contact_sheets/ba_*.png`. Findings
  fixed from footage: moment lines over devices (2a056af); trivial PERFECT
  and early meter (6ad04fb, F-14).
- Group G: first-20 audit (GAME_FEEL_AUDIT), energy discovery (39ca56b);
  48-configuration host renders found text-scale 1.3 overflows (f36b91b,
  F-15); reduced-motion heart (2af1795).
- Final QA APK `build/qa_apk/qa_final18f_67a2ff7.apk`
  (`integration_test/phase18f_final_test.dart`: compare + fresh_session +
  sc_world/sc_discovery/sc_overcharge). Emulator GPU failed again once
  (Impeller "max texture size (0,0)", native abort); cold boot fixed it;
  `sc_discovery` footage from before the failure is black after 54 s and
  must be re-recorded.

- Perf (0265d45, f230bf4, F-17): island shading cached, blur-free glows,
  idle painters stop ticking. Capture size 1280 px for real ≥ 30 fps
  (F-16). Retry no longer repeats the discovery greeting (0a61095).
- QA launcher (7a46f55, F-18): `lib/qa/qa_main.dart` over the shared
  `productionOverrides`; release isolation test.
- Docs written: ELECTRICITY, LIVING_WORLD, DEVICE_CHECKLIST. Version
  0.1.2+3.
- Final evidence run on `build/qa_apk/qa_final18f_f230bf4.apk`
  (`build/phase18f/tools/record_final.sh` → `after_final/`,
  `showcase_final/`, `fresh_player_final/`).
- The emulator's base app is the b03d404 release over the real v11
  private-reset save from the 18E maintenance chain (level 1 after the
  reset from 347): the upgrade test uses it as is.

## Next step

1. When the final run ends: check clips (black/freeze/fps), sheets,
   MANIFEST, showcase assembly, listening copies.
2. Upgrade test on the emulator base app (screens before/after), release
   APK + QA APK (`lib/qa/qa_main.dart`), signing vs b03d404, libapp scan.
3. PERFORMANCE, QA, REPORT docs; matrix reconciliation; three review
   passes; FINAL_COMPLIANCE; review ZIP; remove the before worktree.
