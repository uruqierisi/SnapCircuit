# SNAP CIRCUIT — Phase 18.7 Campaign Recommendations

Status: **recommendations only.** No level, budget, star threshold or
campaign file was changed in Phase 18. Levels 1–100 are untouched. Every
option below needs the owner's decision (GDD §48: core gameplay).

## 1. The fifteen P9 levels that stay easier than their slot

Phase 17 (P9) re-derived the budgets of 57 levels from their proven
optimum. Fifteen of them turned out to be short puzzles (optimum ≤ 12
taps) sitting in advanced or expert slots. Their budgets are now honest,
but the slot label and ribbon promise more than the puzzle asks.

Measured on the shipped files (`assets/levels/campaign/seg_*.json`,
content version 3), against the median optimum of the other levels of the
same class in the same segment:

| Level | Difficulty | Board | Optimum (taps) | Budget | Median optimum of the same class in its segment | Gap |
|---|---|---|---|---|---|---|
| 160 | expert | 7×7 | 10 | 12 | 26 (n=19) | -16 |
| 949 | expert | 6×6 | 9 | 11 | 27 (n=19) | -18 |
| 2,060 | expert | 6×6 | 7 | 9 | 26 (n=19) | -19 |
| 2,838 | advanced | 6×6 | 10 | 13 | 19 (n=29) | -9 |
| 4,120 | expert | 6×6 | 8 | 10 | 24 (n=19) | -16 |
| 4,587 | advanced | 6×6 | 7 | 10 | 20 (n=29) | -13 |
| 4,907 | advanced | 6×6 | 12 | 15 | 22 (n=29) | -10 |
| 4,989 | expert | 6×6 | 10 | 12 | 23 (n=19) | -13 |
| 5,380 | expert | 6×6 | 12 | 14 | 27 (n=19) | -15 |
| 5,747 | advanced | 6×6 | 12 | 15 | 19 (n=29) | -7 |
| 6,217 | advanced | 6×6 | 6 | 9 | 19 (n=29) | -13 |
| 6,577 | advanced | 6×6 | 12 | 15 | 21 (n=29) | -9 |
| 7,249 | expert | 7×7 | 12 | 14 | 25 (n=19) | -13 |
| 9,418 | advanced | 6×6 | 12 | 15 | 22 (n=29) | -10 |
| 9,709 | expert | 6×6 | 8 | 10 | 26 (n=19) | -18 |

**Reading.** The gap is 7–19 taps. The eight expert levels are the
clearest mismatch (13–19 taps below their peers). Fifteen levels are
0.15 % of the 9,900 generated levels and never two in a row, so players
meet them as isolated quick wins, not as a difficulty trend.

**Options.**

| Option | What changes | Risk | Effort |
|---|---|---|---|
| A. Keep as is | Nothing | A short "expert" now and then | None |
| B. Relabel | Difficulty class and ribbon of the 15 drop to match their size (for example expert → standard) | Data change in 14 segments; stars and budget stay; saves unaffected | Small: one data correction like P9, new content version, full validation |
| C. Regenerate | New puzzles for the 15 under the same ids and numbers, with a cost floor for their slot | Changes the puzzles; a best-star record then refers to a different board; full duplicate check | Medium: 14 segments regenerated and revalidated |

**Recommendation: A for launch, B if the owner wants every label to be
literal.** C gives the most consistent curve but changes puzzles for a
0.15 % effect; it is better folded into any future regeneration (P2).

## 2. P2 (no 4×4 boards in late standard slots)

Unchanged since `docs/PHASE17_CONTINUATION_REPORT.md` §3: 495 levels in
segments 51–100 would become new 5×5 or 6×6 puzzles, which touches the
owner rule "no boards enlarged by level number" and needs full
regeneration and revalidation of up to 50 segments.

**Recommendation:** not before launch. If the late game should be
steeper, the audit's P1 and P3 stay inside the current rules and should
come first. If P2 is ever approved, do C above in the same regeneration.

## 3. Map and progression visuals (done in Phase 18)

These change presentation only, not content:

- the map uses the Home sky (day or night) under a contrast veil;
- the map header shows the current world's island and name;
- the world picker shows every world's island, dimmed with a lock until
  it opens;
- the map still builds sectors lazily (`ListView.builder`); the island
  images are decoded at their display size.
