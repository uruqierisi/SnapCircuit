# Phase 18F.1 — Progress and resume point

Read after a context compaction, in this order: `PHASE18F1_MASTER_BRIEF.md`
(authoritative, never edited) → `PHASE18F1_REQUIREMENTS_MATRIX.md` → this
file → `git log` / `git status`.

Baseline: branch `feature/phase-18-premium-quality`, HEAD `838d48c`
(last 18F code commit `51bf40d`). Emulator `emulator-5554` only; never
the owner's phone.

## Done (HEAD 84342f6, 2026-12-22)

- Brief saved; 138-row matrix generated (`tool/qa/phase18f1/`).
- §6 validator `tool/qa/validate_recording.py` + 10 self-tests; all 57
  Phase 18F videos validated (5 FAIL, 51 REVIEW, 1 PASS).
- §5 root cause: the emulator's host-GPU path degrades after 4–11 min;
  workflow and evidence in `PHASE18F1_RECORDING_VALIDATION.md`.
- §7 retry life counter (G-04, G-05); §8 `PHASE18F1_COUNTER_AUDIT.md`.
- §9 victory hierarchy (G-06–G-08, G-11); §11 Option B (G-09, G-10),
  economy simulation `PHASE18F1_OVERCHARGE_ECONOMY.md`.
- §10 Ohmi placement and *relieved* (G-12–G-14); art handoff
  `design-references/phase18f1/ohmi/`.
- §13 sound 2.1 (G-15), `PHASE18F1_AUDIO.md`.
- §12 tier wave survives reduced quality and runs white-hot (G-16).
- §14 plaza rim at level 1, planned pad outlines (G-17, G-18); worlds
  handoff `design-references/phase18f1/worlds/` (G-19).
- §16 Energy Crate claimed live (dark): duplicate taps, HOME during the
  reveal, relaunch, cold restart; double-tap skip-and-collect fixed
  (G-20).
- §17 84-case responsive matrix on real levels 1/190/420/10000; Home
  inset overflow (G-21) and Out of Moves 1.3 overflow (G-22) fixed;
  level-100 host fallback removed (G-23).
- Full suite after 490ace2: 1960 tests pass; format and analyze clean.

## In progress

- Emulator: `crate light`, `first_b dark` (private-reset Profile B),
  `first_a light` (fresh Profile A, levels 1–20) via
  `build/phase18f1/tools/emu_scene_18f1.sh`, APK
  `build/qa_apk/qa_session18f1.apk` (84342f6). Logs:
  `build/evidence/phase18f1/session/logs/`.

## Next

1. §15 audit write-up from those logs (popups per level, Option B grant,
   replay pays nothing, boot timings).
2. §18 performance + 15–20 min stability session.
3. §20 final release + QA APKs (SHA-256), upgrade scenarios A/B/C.
4. §21 recordings (validated workflow), §22 three reviews, §23 docs and
   ZIPs, §24 counts, §25 response.
