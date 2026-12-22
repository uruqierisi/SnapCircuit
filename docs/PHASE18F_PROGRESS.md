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
| C | Victory 2.0, moments, failure/retry, rewards | done (8f69ed7, 59e094f, 527d90c, f4d8566, 2a056af, 6ad04fb, 51bf40d); runtime verified; reward-screen pass done (F-21) |
| D | OVERCHARGE, economy, safeguards | done (8f69ed7, 16fdcc3, c28bc6a); grants stay disabled (F-08) |
| E | Living World | done (1db0ac7, f156d16, 4677009); runtime verified (cmp_home_*, sc_world) |
| F | Ohmi, sound, adaptive music | done (465a4fc, cc7d5f4, a851b89); ORIGINAL + normalized audio in `audio/` |
| G | First 20, fresh player, HUD, accessibility | done (39ca56b, f36b91b, 2af1795); CMP in QA §5/§7 |
| H | Performance, regression, migration, runtime | done (0265d45, f230bf4, 69f55e4, 7e4e791); A/B, upgrade, gates |
| I | Recordings, APKs, docs, ZIP | done: 11 after, 5 showcase scenes, fresh session, 3:53 showcase, MANIFEST, APKs at 51bf40d, docs, ZIP |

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

- Perf commits 69f55e4 (quality governor, F-19) and 7e4e791 (Ohmi
  memo). Release APK and QA APK built at 7e4e791 into
  `build/evidence/phase18f/final/`; signing, permissions, resources and
  `libapp.so` checked (QA §4).
- Upgrade test done on emulator-5554 (QA §7): b03d404 on the 18E reset
  save, levels 1–2 played, then the 7e4e791 release installed in place,
  then levels 3–4 played. Level, coins, lives, settings, Journey,
  events, Undo and Hint counts and the reward protection all kept; no
  maintenance UI.
- Controlled A/B started (`perf_ab.sh`, idle host, cold boot). The first
  attempt hit a refused downgrade of the isolated `.test` app (before
  APK code 2 after final code 3); the scene script now reinstalls only
  `.test` in that case, and the A/B restarted from an empty folder.

- QA presets open on Home (eeb5e56, F-20). CLUTCH scene (ee948a6):
  level 30 won on the last move with BEACON ONLINE, recorded in light.
- Evidence processing:
  - before/after sheets, a coin strip at 10 frames a second, and topic
    stills;
  - the 3:53 showcase (no black frames, still stretches are held results)
    with ORIGINAL and normalized audio;
  - MANIFEST with timelines;
  - measured capture rate: at most 19 distinct frames a second, so
    REC-006 is BLOCKED and F-16 is corrected.
- Gates at ee948a6: 1,830 tests pass; analyze is clean; the campaign
  reproduces.
- Independent code review (subagent): APPROVE, with 3 LOW notes.
- Reward-screen pass on the emulator: Journey, Spin, POWER CHARGE, Store,
  Devices and Looks live; short of coins and the milestone scenes as host
  renders. Journey's counter moved before the coins landed. It is fixed in
  51bf40d (F-21), with a test, and verified on the emulator.
- Release and QA APKs rebuilt at 51bf40d and re-checked; the eeb5e56 APKs
  were moved to `final/superseded/`.

## Next step

Phase 18F is complete. See `docs/PHASE18F_FINAL_COMPLIANCE.md`. Waiting
for the owner:

- the OVERCHARGE grants decision (F-08);
- the phone checklist (DEVICE_CHECKLIST).

Do not start Phase 19 without the owner.
