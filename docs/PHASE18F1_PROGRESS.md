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

- §15 first session: Profile A and Profile B 5/5 each (QA §3).
- §18 stability, 18 minutes: flat RSS and frame times; three per-frame
  fixes (G-25 to G-27); K1-08 left open.
- Release isolation leak fixed (0cf6eb2). Save-recovery notice added
  (G-28, G-30).
- §22 review passes:
  - pass 1: four fixes (G-29 to G-32);
  - pass 2: meter fade fixed (G-33), Ohmi rule kept (G-34), K1-14 and
    K1-15 recorded;
  - pass 3: design items listed for the owner (QA §5).
- §20 final APKs at 32fe484. Upgrade A/B/C repeated at 5fa1f02 and at
  32fe484.
- §21 deliverables:
  - fresh-player take (13 min 40 s, 32fe484);
  - showcase and listening copy;
  - 12 focused before/after cuts;
  - all validated (RECORDING_VALIDATION §4).
- Final checks: format clean, analyze clean, 1,974 tests pass, campaign
  reproducible.

## State

Phase 18F.1 is complete as far as the emulator allows. The final response
and FINAL_COMPLIANCE give the separate counts.

**Waiting on the owner:**
- the phone checklist (`PHASE18F1_OWNER_TEST_CHECKLIST.md`);
- the design items from review pass 3;
- the art follow-ups (handoff ZIP).

Phase 19 has not been started.
