# Phase 17 Difficulty Audit (§19): 10,000-Level Campaign

_Review only. No level file, generator, campaign spec or `lib/` code was
changed. The tables in "Measured data" are produced by
`dart run tool/audit_difficulty.dart` from the shipped level files. Text
outside the generated block is the analysis; rerunning the tool replaces
only the generated block._

## 1. Answer in brief

- **The flat late-game solution length is confirmed.** Mean stored
  solution length goes from 15.2 taps (intermediate, 101–500) to 16.7
  (endgame, 7,501–10,000), +9.9 %. From level 1,001 on it moves only from
  16.3 to 16.7 over 9,000 levels. The median is 15 taps and the p90 is 27
  in every tier from complex onwards. Sector means form plateaus of 27
  sectors (3,901–6,600) and 22 sectors (7,801–10,000) within ±5 %.
- **Move-budget pressure is flatter still.** Mean pressure (solution ÷
  budget) is 0.81 in every tier from 1,001 to 10,000. That is a single
  90-sector plateau. Mean slack is a constant 3.0 moves.
- **What grows:** devices (receivers) 2.66 → 3.84 (+44 %), channels
  1.43 → 2.10 (+47 %, with three-channel boards rising from 0 % to 29 %),
  circuit decision bits 19.1 → 22.6 (+19 %), powered junctions 1.51 →
  1.94 and the campaign score 60.1 → 73.2 (+22 %).
- **What does not grow:** board size (5.35 → 5.49), branching tiles
  (6.7 → 6.9, r = 0.07 against level number), locked tiles (1.72 → 1.75),
  raw search space (40.0 → 41.8 bits) and the solver's median search
  effort (85 nodes at intermediate, about 100 from complex onwards).
- **Why:** solution length is driven by board size (r = 0.92) and the
  wave slot. Neither depends on the tier after level 1,000. The cost per
  board size is the same in every tier (G5), and the size mix is frozen
  at about 20/30/30/20 % (4×4 to 7×7). The move budget is the cost plus a
  slack set by difficulty class, and the class mapping stops changing at
  the complex tier.
- **Repetition is rhythmic, not structural.** No two consecutive levels
  from 101 on share a structural signature. Only 0.1 % of same-sector
  pairs are near-duplicates. Instead, one 10-level wave repeats 990
  times, and its per-slot profile is nearly the same in every tier from
  complex onwards (G6).
- **62 levels exhausted the optimal solver's search budget** and 75 more
  have only a feasible (upper-bound) cost. All 137 have stored solutions
  verified move by move. **Their optimal solution length is not proven by
  the campaign data**, and this audit does not treat it as proven (§4.7).
- **New finding from a capped audit probe (1M nodes, 4× the generation
  cap):** 74 of the 137 now reach a proven optimum. For **57 of them the
  optimum is far below the stored witness**: a mean of 16.7 taps against
  27.2 stored, a median gap of 10, and up to 21 (level 2,060: 28 stored,
  7 optimal). These include 21 of the 62 budget-exhausted levels. Such
  levels were accepted into hard, expert and milestone cost windows on an
  upper bound, so some "milestones" are in fact short puzzles with a very
  loose budget. The remaining 41 exhausted and 22 feasible levels are
  still unproven. Nothing was written back.

## 2. Method

1. `tool/audit_difficulty.dart` loads `campaign_v1.json` and
   `campaign/seg_002…seg_100.json` **one segment at a time**, using the
   same strict parser the game uses (`CampaignSegment.parse`, which
   re-checks schema, witness and budget). For each level it keeps a small
   flat `LevelAudit` record and then drops the segment. At most one
   segment's level objects are alive at once.
2. Every number comes from the stored start board, the stored verified
   solution and the stored metadata. **The solver is not re-run by
   default.** Proven, feasible or exhausted status is the stored
   validation record. It matches the independent re-validation in
   `CAMPAIGN_VALIDATION_10000_REPORT.md` (9,863 / 75 / 62).
3. Optional `--probe-unproven <maxNodes>` re-solves only the 137 levels
   whose cost is not proven, with a **capped** node budget. It is
   deterministic and audit-only: nothing is written back. Results are in
   G11.
4. Aggregation is per world (500 levels), per tier (the spec's tiers plus
   the original 100), per wave slot × tier, and per sector (100 levels,
   appendix G12). Distributions are given as mean / median / p90.
5. Runtime: the full audit takes about 1.5 s for 10,000 levels on the
   development host (3.5 s with VM start-up). The capped probe
   (`--probe-unproven 1000000`, 137 levels) adds 286 s, at most 5.6 s per
   level.

Unit tests for the pure metric functions, the statistics, spike, plateau
and repetition logic: `test/tool/difficulty_audit_test.dart`.

## 3. Metric definitions

| Metric | Definition |
|---|---|
| Stored solution taps | `solution.cost`: clockwise taps from the start board to the stored, verified solution. It equals the optimal solution length only where the cost is proven (9,863 levels). Otherwise it is an upper bound. |
| Tiles to turn | Tiles whose ports differ between start and solution. Each needs at least one rotation. "Required rotations" in the brief is the taps metric; this is the number of distinct tiles touched. |
| Taps per turned tile | Taps ÷ tiles to turn. 1 means every turn is a quarter turn; up to 3 for corners and tees. |
| Board side | Rows (all boards are square). |
| Circuit tiles / non-straight / branching | Non-empty cells; corners + tees + crosses; tees + crosses (three or four ports). |
| Powered junctions | Tees and crosses that carry power in the solution (`metrics.junctions`). |
| Locked | Locked tiles (cannot be rotated). |
| Devices | Required receivers. |
| Channels | Distinct source channels (1–3). |
| Budget, slack, pressure | `moveBudget`; budget − stored taps; stored taps ÷ budget. 1.0 would mean no spare move. |
| Search bits | Σ log2(distinct orientations) over tiles a tap can change: straight 1 bit, corner and tee 2 bits; locked, cross and empty 0. This is log2 of the raw search space. |
| Circuit bits | The same sum over the tiles that carry power in the solution: the decisions the intended circuit depends on. This is the decision-complexity proxy. |
| Solver nodes | Branch-and-bound nodes the solver used on the start board, from generation. It is an effort proxy for a pruning solver, not for a human. |
| Score | `DifficultyMetrics.score`, the campaign's own composite: 2·taps + misoriented + 3·devices + 6·(channels−1) + 2·junctions + locked + rotatable/4. |
| Shape / signature | Shape = size, devices, channels (what the player sees first). Signature = shape plus the exact tile-type and lock counts. |
| Near-duplicate | Same shape, and tile-type vectors (S, C, T, X, E, locked) differ by ≤ 2 tiles in total. This is a coarse structural likeness. The validator's topology fingerprints already prove that no two levels are identical up to rotation or reflection. |
| Raw spike | Score or taps > 2 × the median of the surrounding 10 levels (±5). |
| Wave-adjusted spike | Score or taps > 1.5 × the median of the other levels with the same last digit in the same sector (levels meant to be equally hard). |
| Plateau | ≥ 5 consecutive sectors whose mean stays within ±5 % of the run's first sector. |

## 4. Findings

### 4.1 Solution length is flat, and why

| Tier | Mean taps | Median | p90 |
|---|---|---|---|
| intermediate 101–500 | 15.2 | 14 | 25 |
| advanced 501–1,000 | 15.4 | 14 | 26 |
| complex 1,001–2,500 | 16.3 | 15 | 27 |
| expert 2,501–5,000 | 16.4 | 15 | 27 |
| master 5,001–7,500 | 16.6 | 15 | 27 |
| endgame 7,501–10,000 | 16.7 | 15 | 27 |

The least-squares slope of sector means is 0.10 taps per 1,000 levels.
Tiles to turn follow the same pattern (8.8 → 10.0).

The mechanism is visible in the data (G5, G6, G7):

1. **Taps are set by board size.** Per-level correlation with board side
   is r = 0.92. Mean taps per size are the same in every tier: about 7 on
   4×4, 12 on 5×5, 20 on 6×6 and 27 on 7×7.
2. **The size mix stops changing at level 1,001.** It stays at about
   20 % 4×4, 30 % 5×5, 30 % 6×6 and 20 % 7×7 in the complex, expert,
   master and endgame tiers. The spec chooses sizes by wave slot, never by
   tier, apart from one switch at the complex tier (owner brief: no boards
   enlarged by level number).
3. **The cost window depends only on the wave slot**
   (`LevelProfile.costFor`). So expert and milestone levels already sit
   near the 7×7 ceiling: 24.5–27.0 mean taps against a band maximum of 32
   (max seen: 32). They cannot get longer without a larger band or board.
4. The only tier effect on length is the complex-tier switch that adds
   7×7 to challenging and hard waves. It explains the step from 15.4 to
   16.3 at level 1,001. After that, nothing in the spec moves length.

### 4.2 Budget pressure is constant

Budget = taps + slack, and slack comes from the difficulty class
(`MoveBudgetPolicy`). From the complex tier on, the wave-to-class mapping
is the same for every tier. So mean pressure is 0.81 and mean slack is
3.0 in every world from W3 to W20. Per wave slot (G6), pressure ranges
from 0.66 on relaxed levels to 0.93 on milestones, identical in every
tier from 1,001.

On expert and milestone levels the slack is 2 (proven) or 3 (upper
bound). Rotation is clockwise only, so one overshoot on a corner or tee
costs 3 extra taps. These levels are already tight in a way that taps
alone do not show.

### 4.3 Which dimensions do grow

| Dimension | intermediate → endgame | Slope per 1,000 (r) |
|---|---|---|
| Devices | 2.66 → 3.84 (+44 %) | +0.098 (0.88) |
| Channels | 1.43 → 2.10 (+47 %) | +0.058 (0.90) |
| Circuit bits | 19.1 → 22.6 (+19 %) | +0.27 (0.71) |
| Score | 60.1 → 73.2 (+22 %) | +1.04 (0.81) |
| Powered junctions | 1.51 → 1.94 | – |
| Tiles to turn | 8.8 → 10.0 (+15 %) | +0.092 (0.62) |

Inside each wave slot, growth is strongest in the lower and middle slots.
Relaxed devices go 1.99 → 2.65. Challenging circuit bits go 20.0 → 27.1
and challenging taps 16.3 → 20.3, because 7×7 joins that slot. The expert
and milestone slots are already at the ceiling for taps (about 25 and 27)
and grow only in devices and channels.

Flat dimensions: board side, branching tiles (tees and crosses on the
board, r = 0.07), locked tiles (spec: `mix(n, 5) % (size − 1)`, with no
tier term), raw search bits, and the median solver effort (about 100
nodes from complex onwards). More devices and channels on the same number
of circuit tiles (about 29.5) add constraints. Constraints can also make
deduction *easier*. The flat solver effort hints at that. It is not proof
of human difficulty, and only playtesting can settle it.

### 4.4 Spikes

Raw spikes (G8) are mostly the wave design working as intended. A 7×7
milestone next to 4×4 relaxed levels is 3–4 times its neighbourhood
median: for example 2,236 (31 taps against a median of 7.5) and 2,490.
That is the "breathing" the spec asks for, not a defect.

Wave-adjusted spikes are the real irregularities: 609 score spikes, 5.4
to 7.8 % of each tier's levels. **All of the top 15 are
standard-wave 6×6 levels.** The standard slot allows sizes 4×4, 5×5 and
6×6, and 6×6 needs about 20 taps against about 7 on 4×4. So one "standard"
level can be 2.2–2.6 times harder than its sibling slots (for example
9,955, 9,315 and 413). This variance comes from the spec, so the
generator cannot fix it alone.

### 4.5 Plateaus

- Stored taps: 101–800, 1,101–2,800, 2,901–3,800, 3,901–6,600 (27
  sectors), 6,701–7,700 and 7,801–10,000 (22 sectors).
- Budget pressure: **1,001–10,000 is one plateau (90 sectors)** at 0.81.
- Devices: 5,001–8,100 (31 sectors) at 3.78.
- Score still creeps between plateaus: 67.8 → 70.6 → 72.0 → 74.1. The
  composite rises slowly because of devices and channels, while taps
  and pressure do not.

### 4.6 Repetitiveness

- **Structural:** no repeats. From level 101 on, no two consecutive
  levels share a signature. Near-duplicate same-sector pairs are 0.0–0.2
  % per tier (308 of 495,000 pairs overall). The longest run of one shape
  is 3–4 levels. Each sector has a median of 22–24 distinct shapes. The
  validator's fingerprints confirm 10,000 unique topologies.
- **Rhythmic:** the risk is here. The same 10-level wave (relaxed ×2,
  standard ×3, challenging ×2, hard, expert, milestone) repeats 990
  times. From level 1,001 its per-slot profile hardly changes (G6). Relaxed
  levels average 8.1–8.4 taps in every tier, standard levels 11.9–12.3 and
  milestones 26–27. After a few worlds a player meets the same difficulty
  curve every ten levels for 9,000 levels, with only devices and channels
  shifting slowly.
- Board size repeats between neighbours 32–36 % of the time. That is
  about what four or five sizes in rotation give, so it is not a concern.

### 4.7 The 62 budget-exhausted levels (and 75 feasible)

- 62 levels hit the optimal solver's search budget (250k nodes) without
  any solver answer. 75 more got a solution, but the search stopped
  before it could prove it minimal. **For all 137, the stored solution is
  verified move by move and proves the level solvable within its budget.
  Their optimal solution length is NOT proven.** The stored tap count is
  only an upper bound, and this audit counts it at that value. It may
  overstate their true minimum.
- They are not typical levels. They average 27–28 stored taps (against
  16.2 for proven levels), 6.4–6.95 board side and 4.3–4.8 devices. They
  are mostly challenging, hard, expert and milestone slots on 6×6 and 7×7
  boards (full list in G11). They are 1.4 % of levels 101–10,000, so they
  cannot change any tier mean by more than about 0.15 taps. The
  flat-length finding does not depend on them.
- Budget consequence: for expert levels `MoveBudgetPolicy` gives an
  unproven cost one extra slack move (3 instead of 2). Wherever the true
  optimum is below the stored witness, the real slack is larger still.
  The probe below confirms this for 57 levels.
- **Capped probe (G11).** Running `--probe-unproven 1000000` re-solved the
  137 levels in 286 s. Results: 74 optimal, 22 feasible, 41 unknown.
  - 57 of the 74 have a **proven optimum below the stored witness**: 599
    taps in total, a mean of 27.2 stored against 16.7 optimal, a median gap
    of 10 and a maximum of 21. 15 of them have an optimum of 12 taps or
    fewer, for example 2,060 (milestone, 28 → 7), 6,217 (26 → 6), 4,120 (milestone, 28 → 8), 4,587 (23 → 7) and 9,709 (expert, 26 →
    8).
  - 21 of the 62 budget-exhausted levels are among them. Every exhausted
    level the probe could settle turned out cheaper than its witness. The
    other 41 exhausted levels are still **unproven**. The pattern makes
    it likely that many of them are also easier than stored, but that is
    **not proven** and is not claimed.
  - These are proofs by the same exhaustive branch and bound as the
    shipped validator, with a larger node cap. They are audit results
    only: no metadata, budget or star threshold was changed.
  - Effect on the flat-length finding: at most −0.16 taps on a tier mean
    (intermediate and advanced), and −0.04 to −0.06 from complex on. The
    conclusion stands.
  - Effect on design intent: the generator checks the cost window and
    the difficulty profile against the **witness**, an upper bound. Levels
    whose witness is loose were therefore placed in hard, expert and
    milestone slots while their real minimum is relaxed or standard
    sized. Their move budget (witness + slack) leaves 10–20 spare moves.
    This is a downward difficulty spike that the stored numbers hide.

## 5. Proposals (not applied)

None of these has been applied. Each one changes generated content. So
each needs: a new spec version (`campaignV2Version` 2 → 3), regeneration
of **only** the affected segments, full re-validation of those segments
(`validate_campaign_v2.dart --range` plus the campaign-wide duplicate check
with `--all`), `generate_campaign_v2.dart --check` clean on every segment
left unchanged, and updated reports. **Never touch levels 1–100**
(`campaign_v1.json`) **and never change a level id or number.** The game
is not yet published, but level content already exists on test devices'
saves. A regenerated level keeps its id, so a save's stars would then
point at different content. That is acceptable before launch, but it
must be a deliberate owner decision. All of them target a range such as
2,501–10,000 (segments 26–100) or 5,001–10,000 (segments 51–100), never
the onboarding tiers.

| # | Proposal | Evidence | Expected effect | Cost / risk |
|---|---|---|---|---|
| P1 | **Tier-scaled cost window.** In `costFor`, raise the lower fraction for the challenging, hard and expert waves by tier (for example hard 0.45 → 0.60 and expert 0.50 → 0.65 in master and endgame). Keep relaxed and standard as they are. | §4.1: taps depend only on size and wave; the challenging and hard slots sit well below their band. | Hard and challenging slots gain about 1–3 taps in late tiers; the wave still breathes. | Lower acceptance rate and longer generation (already 357k seeds for 9,900 levels). Longer solutions also produce more budget-exhausted results (the unproven group averages 27 taps), so this should be combined with P5. Medium risk. |
| P2 | **Drop 4×4 from late standard waves** (for example `[5, 6]` from master on). | §4.1: 4×4 is 20 % of late levels at about 7.5 taps; §4.4: the 4×4–6×6 spread causes the standard-slot spikes. | Estimated mean +1.0 tap (0.20 × (12.3 − 7.5)) and fewer wave-adjusted spikes. | Touches the owner rule "no boards enlarged by level number". **Owner decision.** Small screens are unaffected (6×6 is already common). |
| P3 | **Tie board size to the slot within the standard wave** (x3 → smallest, x5 → largest) instead of a random rotation. | §4.4: all top-15 wave-adjusted spikes are standard 6×6 levels. | Smoother within-wave curve; spikes become a planned ramp. | Changes the size sequence and therefore the "neighbours differ" variety. Low risk. |
| P4 | **Tier-aware slack for the hard and advanced classes** (3 → 2 from master on), proven-optimal levels only. | §4.2: pressure is 0.81 for 9,000 levels; slack is the only budget lever. | Pressure +0.03–0.05 on those slots without longer solutions. | **High frustration risk**: clockwise-only rotation makes one overshoot cost 3 taps. `MoveBudgetPolicy` is shared with levels 1–100, so it needs a v2-only override, not a policy change. Playtest first. Lowest priority. |
| P5 | **Require a proven optimum on every accepted candidate from 101 on** (reject `feasible` and `unknown` at generation, try the next seed), or at least judge the cost window on a proven cost. | §4.7: 137 levels rest on an upper bound; the probe proved 57 of them 1–21 taps shorter than stored (2,060: milestone, 7 taps). | The cost windows and difficulty labels mean what they say; no hidden easy milestones. | More seeds per level; some 7×7 profiles may need the relaxed variant chain. Low gameplay risk. **Highest priority.** |
| P9 | **Regenerate the 57 levels with a probe-proven cheaper optimum and the 41 + 22 still-unproven levels** (or, as the smallest change, only those in hard, expert and milestone slots), under P5. Keep ids and numbers. | §4.7: their budgets leave 10–20 spare moves and their slot labels overstate them. | Removes the hidden downward spikes. | 137 levels in about 90 segments must be regenerated and re-validated, with a full duplicate check. Alternatively, keep the puzzles and only re-derive cost, budget and stars from the proven optimum. That needs a new level-file version and must never touch 1–100. Owner decision. |
| P6 | **Make branching a tier lever:** a minimum count of powered junctions for the challenging slot and above, rising with tier (for example ≥ 2 in master and ≥ 3 in endgame on 6×6 and 7×7). | §4.3: branching tiles are flat (r = 0.07); junctions only 1.5 → 1.9. | More decision-rich circuits with the same tap count. | A generator filter only, but the acceptance rate falls. Medium. |
| P7 | **Vary the wave template per world** (for example two or three 10-level templates with the same no-cliff rule, chosen by world). | §4.6: one rhythm repeats 990 times. | Less rhythmic monotony; the same average difficulty. | Changes the `Wave.of` mapping and so the difficulty labels and reports for those levels. Low risk; needs owner taste. |
| P8 | **Do not raise difficulty through locked tiles** without a measurement first. | §4.3: locks are random and flat; their effect on human difficulty is unknown. A lock removes choices but can also act as a misleading fixed piece. | – | Study only. |

Recommended order: **P5 and P9 first.** They fix a correctness gap
between labels and real difficulty, whatever the owner decides about the
slope. Then, if the owner wants a steeper late game, **P1 and P3** (low risk, all inside the current rules), then P2 (needs an
owner decision), then P6 and P7. P4 only after playtesting.

## Measured data

<!-- audit:generated:begin -->

_Generated by `dart run tool/audit_difficulty.dart` from the shipped level files: 10000 levels in 100 segments, 365.8 s on the host. Read-only: no level was changed._

### G1. Trend by tier

| Proxy (mean) | original 1–100 | intermediate 101–500 | advanced 501–1000 | complex 1001–2500 | expert 2501–5000 | master 5001–7500 | endgame 7501–10000 | Δ intermediate → endgame | Slope / 1,000 levels (r) |
|---|---|---|---|---|---|---|---|---|---|
| Stored solution taps | 13.95 | 15.18 | 15.42 | 16.32 | 16.38 | 16.62 | 16.69 | +9.9 % | 0.102 (0.55) |
| Tiles to turn | 8.28 | 8.75 | 8.91 | 9.65 | 9.75 | 9.98 | 10.02 | +14.5 % | 0.092 (0.62) |
| Budget pressure | 0.76 | 0.78 | 0.79 | 0.81 | 0.81 | 0.81 | 0.81 | +4.9 % | 0.002 (0.54) |
| Slack | 3.50 | 3.52 | 3.32 | 3.00 | 3.01 | 3.01 | 3.01 | -14.7 % | -0.021 (-0.49) |
| Board side | 5.05 | 5.35 | 5.33 | 5.47 | 5.50 | 5.49 | 5.49 | +2.6 % | 0.008 (0.29) |
| Devices | 3.26 | 2.66 | 3.01 | 3.24 | 3.47 | 3.77 | 3.84 | +44.2 % | 0.098 (0.88) |
| Channels | 1.65 | 1.43 | 1.50 | 1.75 | 1.80 | 1.92 | 2.10 | +47.2 % | 0.058 (0.90) |
| Branching tiles | 5.83 | 6.68 | 6.66 | 6.96 | 7.10 | 7.09 | 6.90 | +3.3 % | 0.007 (0.07) |
| Locked tiles | 2.20 | 1.72 | 1.67 | 1.70 | 1.76 | 1.75 | 1.75 | +1.7 % | 0.004 (0.09) |
| Circuit bits | 18.72 | 19.09 | 19.85 | 21.17 | 21.71 | 22.37 | 22.64 | +18.6 % | 0.273 (0.71) |
| Search bits | 34.44 | 39.96 | 39.93 | 41.70 | 41.87 | 41.82 | 41.83 | +4.7 % | 0.101 (0.24) |
| Score | 61.01 | 60.10 | 62.77 | 67.63 | 69.36 | 72.02 | 73.23 | +21.9 % | 1.038 (0.81) |

### G2. Per world: solution length and move budget

| Group | Levels | Stored solution taps (mean / median / p90) | Tiles to turn (mean) | Taps per turned tile | Budget (mean) | Slack (mean) | Budget pressure (mean / median / p90) | Not proven optimal (feasible + exhausted) |
|---|---|---|---|---|---|---|---|---|
| W1 Starter Power Grid | 500 | 14.9 / 14 / 25 | 8.7 | 1.76 | 18.5 | 3.52 | 0.77 / 0.80 / 0.92 | 8 + 4 |
| W2 Relay District | 500 | 15.4 / 14 / 26 | 8.9 | 1.76 | 18.7 | 3.32 | 0.79 / 0.81 / 0.93 | 7 + 1 |
| W3 Robotics Laboratory | 500 | 16.3 / 15 / 27 | 9.6 | 1.73 | 19.3 | 3.00 | 0.81 / 0.83 / 0.93 | 2 + 1 |
| W4 Battery Factory | 500 | 16.4 / 15 / 27 | 9.7 | 1.72 | 19.4 | 3.00 | 0.81 / 0.83 / 0.93 | 2 + 6 |
| W5 Neon Network | 500 | 16.3 / 15 / 27 | 9.7 | 1.72 | 19.3 | 3.01 | 0.81 / 0.83 / 0.93 | 3 + 3 |
| W6 High Voltage Station | 500 | 16.2 / 15 / 26 | 9.6 | 1.71 | 19.2 | 3.01 | 0.81 / 0.83 / 0.93 | 5 + 3 |
| W7 Industrial Automation | 500 | 16.6 / 15 / 27 | 9.8 | 1.71 | 19.6 | 3.01 | 0.82 / 0.83 / 0.93 | 4 + 2 |
| W8 Solar Research Facility | 500 | 16.4 / 15 / 27.1 | 9.7 | 1.72 | 19.4 | 3.02 | 0.81 / 0.83 / 0.93 | 10 + 4 |
| W9 Fusion Laboratory | 500 | 16.2 / 15 / 26 | 9.7 | 1.68 | 19.2 | 3.01 | 0.81 / 0.83 / 0.92 | 4 + 2 |
| W10 Underground Power Vault | 500 | 16.5 / 15 / 27 | 9.8 | 1.70 | 19.5 | 3.01 | 0.81 / 0.83 / 0.93 | 2 + 5 |
| W11 Quantum Circuit Center | 500 | 16.8 / 15 / 27.1 | 10.1 | 1.70 | 19.8 | 3.00 | 0.82 / 0.83 / 0.93 | 2 + 3 |
| W12 Autonomous City | 500 | 16.7 / 15 / 27 | 10.0 | 1.68 | 19.7 | 3.00 | 0.81 / 0.83 / 0.93 | 5 + 3 |
| W13 Magnetic Core | 500 | 16.4 / 15 / 27 | 9.9 | 1.68 | 19.4 | 3.00 | 0.81 / 0.83 / 0.93 | 2 + 4 |
| W14 Orbital Power Station | 500 | 16.4 / 15 / 27 | 10.0 | 1.68 | 19.5 | 3.01 | 0.81 / 0.83 / 0.93 | 2 + 3 |
| W15 Deep Energy Reactor | 500 | 16.8 / 16 / 27 | 10.0 | 1.70 | 19.8 | 3.01 | 0.82 / 0.84 / 0.93 | 3 + 3 |
| W16 Cryogenic Laboratory | 500 | 16.5 / 15 / 27.1 | 9.9 | 1.70 | 19.6 | 3.01 | 0.81 / 0.83 / 0.93 | 3 + 3 |
| W17 Electric Megacity | 500 | 16.7 / 16 / 27 | 10.1 | 1.67 | 19.7 | 3.01 | 0.82 / 0.84 / 0.93 | 8 + 2 |
| W18 Advanced Fusion Grid | 500 | 16.6 / 15 / 28 | 10.1 | 1.68 | 19.6 | 3.00 | 0.81 / 0.83 / 0.93 | 1 + 5 |
| W19 Infinite Power Network | 500 | 16.9 / 15 / 27 | 10.1 | 1.70 | 20.0 | 3.00 | 0.82 / 0.83 / 0.93 | 2 + 1 |
| W20 Ultimate Circuit Core | 500 | 16.6 / 15 / 27 | 9.9 | 1.70 | 19.6 | 3.00 | 0.82 / 0.83 / 0.93 | 0 + 4 |

### G3. Per world: structure and decision complexity

| Group | Board side | Circuit tiles | Non-straight | Branching (tee+cross) | Powered junctions | Locked | Devices (receivers) | Channels 1/2/3 | Search bits | Circuit bits | Solver nodes (median) | Score (mean / median / p90) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| W1 Starter Power Grid | 5.29 | 27.2 | 17.7 | 6.51 | 1.62 | 1.82 | 2.78 | 279/206/15 | 38.9 | 19.0 | 83 | 60.3 / 57 / 99 |
| W2 Relay District | 5.33 | 27.6 | 18.0 | 6.66 | 1.77 | 1.67 | 3.01 | 248/252/0 | 39.9 | 19.9 | 97 | 62.8 / 60 / 102 |
| W3 Robotics Laboratory | 5.45 | 29.1 | 18.6 | 6.79 | 1.66 | 1.63 | 3.24 | 174/270/56 | 41.6 | 21.1 | 101 | 67.4 / 63 / 109 |
| W4 Battery Factory | 5.49 | 29.3 | 18.7 | 7.01 | 1.61 | 1.72 | 3.20 | 174/274/52 | 41.6 | 21.1 | 103 | 67.4 / 62 / 110 |
| W5 Neon Network | 5.48 | 29.4 | 18.9 | 7.07 | 1.83 | 1.76 | 3.28 | 174/284/42 | 41.9 | 21.4 | 115 | 68.0 / 64 / 109 |
| W6 High Voltage Station | 5.46 | 29.1 | 18.5 | 6.98 | 1.87 | 1.73 | 3.49 | 173/250/77 | 41.2 | 21.6 | 98 | 68.8 / 66 / 109 |
| W7 Industrial Automation | 5.55 | 30.0 | 19.2 | 7.16 | 1.96 | 1.86 | 3.49 | 163/268/69 | 42.6 | 22.1 | 115 | 70.4 / 66.5 / 110.1 |
| W8 Solar Research Facility | 5.49 | 29.4 | 18.9 | 7.07 | 1.96 | 1.76 | 3.46 | 170/267/63 | 41.9 | 21.6 | 99 | 69.3 / 64 / 113 |
| W9 Fusion Laboratory | 5.49 | 29.4 | 18.8 | 7.11 | 1.91 | 1.76 | 3.44 | 170/267/63 | 41.6 | 21.9 | 105 | 68.8 / 64 / 110 |
| W10 Underground Power Vault | 5.50 | 29.5 | 18.8 | 7.16 | 1.84 | 1.72 | 3.47 | 158/275/67 | 42.1 | 21.4 | 112 | 69.5 / 66 / 111 |
| W11 Quantum Circuit Center | 5.53 | 29.9 | 18.8 | 7.14 | 2.03 | 1.81 | 3.77 | 112/305/83 | 42.3 | 22.4 | 104 | 72.6 / 67 / 116.1 |
| W12 Autonomous City | 5.49 | 29.5 | 18.5 | 7.07 | 2.09 | 1.75 | 3.80 | 118/304/78 | 41.8 | 22.4 | 106 | 72.2 / 68.5 / 114 |
| W13 Magnetic Core | 5.47 | 29.3 | 18.6 | 7.08 | 2.09 | 1.78 | 3.76 | 110/303/87 | 41.5 | 22.3 | 102 | 71.6 / 70 / 113 |
| W14 Orbital Power Station | 5.46 | 29.2 | 18.3 | 7.02 | 2.08 | 1.75 | 3.77 | 119/309/72 | 41.1 | 22.2 | 92 | 71.5 / 65.5 / 114 |
| W15 Deep Energy Reactor | 5.50 | 29.6 | 18.9 | 7.15 | 2.12 | 1.65 | 3.75 | 134/293/73 | 42.3 | 22.6 | 112 | 72.1 / 69 / 113 |
| W16 Cryogenic Laboratory | 5.46 | 29.1 | 18.5 | 7.01 | 1.86 | 1.77 | 3.81 | 93/257/150 | 41.5 | 22.4 | 95 | 72.5 / 68 / 116 |
| W17 Electric Megacity | 5.51 | 29.6 | 18.4 | 6.92 | 2.02 | 1.78 | 3.86 | 102/257/141 | 41.9 | 22.8 | 103 | 73.6 / 71 / 114 |
| W18 Advanced Fusion Grid | 5.48 | 29.4 | 18.6 | 6.91 | 1.86 | 1.62 | 3.79 | 88/265/147 | 41.9 | 22.5 | 95 | 72.7 / 69 / 117.1 |
| W19 Infinite Power Network | 5.53 | 30.0 | 18.8 | 6.99 | 2.04 | 1.86 | 3.90 | 97/253/150 | 42.4 | 23.1 | 118 | 74.5 / 71 / 117 |
| W20 Ultimate Circuit Core | 5.47 | 29.2 | 18.4 | 6.69 | 1.94 | 1.72 | 3.83 | 102/252/146 | 41.6 | 22.4 | 96 | 72.8 / 69 / 114 |

### G4. Per tier

| Group | Levels | Stored solution taps (mean / median / p90) | Tiles to turn (mean) | Taps per turned tile | Budget (mean) | Slack (mean) | Budget pressure (mean / median / p90) | Not proven optimal (feasible + exhausted) |
|---|---|---|---|---|---|---|---|---|
| original 1–100 | 100 | 13.9 / 13 / 22 | 8.3 | 1.71 | 17.4 | 3.50 | 0.76 / 0.81 / 0.90 | 0 + 0 |
| intermediate 101–500 | 400 | 15.2 / 14 / 25 | 8.8 | 1.77 | 18.7 | 3.52 | 0.78 / 0.80 / 0.93 | 8 + 4 |
| advanced 501–1000 | 500 | 15.4 / 14 / 26 | 8.9 | 1.76 | 18.7 | 3.32 | 0.79 / 0.81 / 0.93 | 7 + 1 |
| complex 1001–2500 | 1500 | 16.3 / 15 / 27 | 9.7 | 1.72 | 19.3 | 3.00 | 0.81 / 0.83 / 0.93 | 7 + 10 |
| expert 2501–5000 | 2500 | 16.4 / 15 / 27 | 9.8 | 1.70 | 19.4 | 3.01 | 0.81 / 0.83 / 0.93 | 25 + 16 |
| master 5001–7500 | 2500 | 16.6 / 15 / 27 | 10.0 | 1.69 | 19.6 | 3.01 | 0.81 / 0.83 / 0.93 | 14 + 16 |
| endgame 7501–10000 | 2500 | 16.7 / 15 / 27 | 10.0 | 1.69 | 19.7 | 3.01 | 0.81 / 0.83 / 0.93 | 14 + 15 |

| Group | Board side | Circuit tiles | Non-straight | Branching (tee+cross) | Powered junctions | Locked | Devices (receivers) | Channels 1/2/3 | Search bits | Circuit bits | Solver nodes (median) | Score (mean / median / p90) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| original 1–100 | 5.05 | 24.7 | 15.8 | 5.83 | 2.06 | 2.20 | 3.26 | 50/35/15 | 34.4 | 18.7 | 59 | 61.0 / 59.5 / 97 |
| intermediate 101–500 | 5.35 | 27.8 | 18.1 | 6.68 | 1.51 | 1.72 | 2.66 | 229/171/0 | 40.0 | 19.1 | 85 | 60.1 / 56 / 99.1 |
| advanced 501–1000 | 5.33 | 27.6 | 18.0 | 6.66 | 1.77 | 1.67 | 3.01 | 248/252/0 | 39.9 | 19.9 | 97 | 62.8 / 60 / 102 |
| complex 1001–2500 | 5.47 | 29.3 | 18.7 | 6.96 | 1.70 | 1.70 | 3.24 | 522/828/150 | 41.7 | 21.2 | 108 | 67.6 / 62.5 / 109 |
| expert 2501–5000 | 5.50 | 29.5 | 18.8 | 7.10 | 1.91 | 1.76 | 3.47 | 834/1327/339 | 41.9 | 21.7 | 106 | 69.4 / 65 / 111 |
| master 5001–7500 | 5.49 | 29.5 | 18.6 | 7.09 | 2.08 | 1.75 | 3.77 | 593/1514/393 | 41.8 | 22.4 | 103 | 72.0 / 68 / 114 |
| endgame 7501–10000 | 5.49 | 29.5 | 18.6 | 6.90 | 1.94 | 1.75 | 3.84 | 482/1284/734 | 41.8 | 22.6 | 100 | 73.2 / 70 / 116 |

### G5. Stored solution taps by board size and tier

| Tier | 3x3 | 4x4 | 5x5 | 6x6 | 7x7 |
|---|---|---|---|---|---|
| original 1–100 | 5.5 (10) | 8.4 (25) | 13.2 (25) | 18.7 (30) | 23.8 (10) |
| intermediate 101–500 | – | 6.8 (73) | 11.9 (156) | 19.9 (128) | 27.3 (43) |
| advanced 501–1000 | 4.3 (3) | 7.0 (100) | 12.3 (176) | 20.1 (171) | 27.7 (50) |
| complex 1001–2500 | 5.5 (8) | 7.3 (308) | 11.9 (443) | 20.1 (447) | 27.0 (294) |
| expert 2501–5000 | 4.2 (9) | 7.2 (466) | 12.0 (772) | 20.0 (775) | 26.7 (478) |
| master 5001–7500 | 4.7 (13) | 7.4 (491) | 12.2 (764) | 20.4 (716) | 27.0 (516) |
| endgame 7501–10000 | 4.1 (10) | 7.5 (499) | 12.3 (756) | 20.5 (724) | 27.0 (511) |
| **max seen** | 9 | 11 | 19 | 28 | 32 |

Board-size mix per tier:

| Tier | 3x3 | 4x4 | 5x5 | 6x6 | 7x7 |
|---|---|---|---|---|---|
| original 1–100 | 10.0 % | 25.0 % | 25.0 % | 30.0 % | 10.0 % |
| intermediate 101–500 | 0.0 % | 18.3 % | 39.0 % | 32.0 % | 10.8 % |
| advanced 501–1000 | 0.6 % | 20.0 % | 35.2 % | 34.2 % | 10.0 % |
| complex 1001–2500 | 0.5 % | 20.5 % | 29.5 % | 29.8 % | 19.6 % |
| expert 2501–5000 | 0.4 % | 18.6 % | 30.9 % | 31.0 % | 19.1 % |
| master 5001–7500 | 0.5 % | 19.6 % | 30.6 % | 28.6 % | 20.6 % |
| endgame 7501–10000 | 0.4 % | 20.0 % | 30.2 % | 29.0 % | 20.4 % |

### G6. Wave slot × tier (levels 101+)

**Mean stored solution taps**

| Tier | relaxed | standard | challenging | hard | expert | milestone |
|---|---|---|---|---|---|---|
| intermediate 101–500 | 8.2 | 11.4 | 16.3 | 17.9 | 25.4 | 25.4 |
| advanced 501–1000 | 8.1 | 11.9 | 16.9 | 17.8 | 24.7 | 26.0 |
| complex 1001–2500 | 8.1 | 11.9 | 19.5 | 20.7 | 24.6 | 26.9 |
| expert 2501–5000 | 8.4 | 12.0 | 19.6 | 21.1 | 24.5 | 26.1 |
| master 5001–7500 | 8.4 | 12.3 | 20.0 | 21.3 | 24.7 | 26.8 |
| endgame 7501–10000 | 8.4 | 12.2 | 20.3 | 20.6 | 25.2 | 27.0 |

**Mean budget pressure**

| Tier | relaxed | standard | challenging | hard | expert | milestone |
|---|---|---|---|---|---|---|
| intermediate 101–500 | 0.61 | 0.72 | 0.84 | 0.85 | 0.92 | 0.92 |
| advanced 501–1000 | 0.66 | 0.73 | 0.84 | 0.85 | 0.92 | 0.92 |
| complex 1001–2500 | 0.66 | 0.78 | 0.86 | 0.87 | 0.92 | 0.93 |
| expert 2501–5000 | 0.67 | 0.79 | 0.86 | 0.87 | 0.92 | 0.93 |
| master 5001–7500 | 0.66 | 0.79 | 0.86 | 0.87 | 0.92 | 0.93 |
| endgame 7501–10000 | 0.67 | 0.79 | 0.86 | 0.87 | 0.92 | 0.93 |

**Mean devices**

| Tier | relaxed | standard | challenging | hard | expert | milestone |
|---|---|---|---|---|---|---|
| intermediate 101–500 | 1.99 | 1.92 | 2.96 | 2.98 | 3.52 | 4.47 |
| advanced 501–1000 | 1.78 | 2.59 | 2.99 | 3.64 | 4.44 | 4.76 |
| complex 1001–2500 | 2.33 | 2.74 | 3.23 | 3.99 | 4.47 | 4.61 |
| expert 2501–5000 | 2.64 | 2.77 | 4.01 | 4.09 | 4.55 | 4.44 |
| master 5001–7500 | 2.71 | 3.22 | 4.04 | 4.19 | 5.10 | 5.24 |
| endgame 7501–10000 | 2.65 | 3.21 | 4.30 | 4.52 | 5.18 | 5.16 |

**Mean circuit bits**

| Tier | relaxed | standard | challenging | hard | expert | milestone |
|---|---|---|---|---|---|---|
| intermediate 101–500 | 10.8 | 14.4 | 20.0 | 21.6 | 31.3 | 33.2 |
| advanced 501–1000 | 10.7 | 15.6 | 21.0 | 22.2 | 31.6 | 34.4 |
| complex 1001–2500 | 11.1 | 16.1 | 24.9 | 25.8 | 30.8 | 34.9 |
| expert 2501–5000 | 12.0 | 16.3 | 25.4 | 27.8 | 32.2 | 33.4 |
| master 5001–7500 | 12.7 | 17.0 | 26.3 | 27.3 | 32.3 | 35.2 |
| endgame 7501–10000 | 12.6 | 17.0 | 27.1 | 27.1 | 33.2 | 35.7 |

**Mean score**

| Tier | relaxed | standard | challenging | hard | expert | milestone |
|---|---|---|---|---|---|---|
| intermediate 101–500 | 34.9 | 44.7 | 63.9 | 69.8 | 96.6 | 102.9 |
| advanced 501–1000 | 33.4 | 49.7 | 66.9 | 72.6 | 99.2 | 106.2 |
| complex 1001–2500 | 35.8 | 51.9 | 77.6 | 84.1 | 100.7 | 109.1 |
| expert 2501–5000 | 38.4 | 52.5 | 81.6 | 88.5 | 102.0 | 105.6 |
| master 5001–7500 | 40.6 | 55.3 | 83.4 | 89.5 | 104.4 | 112.3 |
| endgame 7501–10000 | 40.7 | 55.2 | 87.9 | 89.2 | 106.7 | 113.6 |

### G7. Coupling of solution length and complexity

| Proxy | r with stored taps (levels 101+) |
|---|---|
| Tiles to turn | 0.95 |
| Budget pressure | 0.92 |
| Slack | -0.72 |
| Board side | 0.92 |
| Devices | 0.77 |
| Channels | 0.67 |
| Branching tiles | 0.62 |
| Locked tiles | 0.32 |
| Circuit bits | 0.91 |
| Search bits | 0.90 |
| Score | 0.98 |

### G8. Spikes

Raw spikes: proxy > 2 × the median of the surrounding 10 levels (±5). Wave-adjusted spikes: proxy > 1.5 × the median of the same wave slot (same last digit) in the same sector, i.e. compared with levels that are *meant* to be equally hard (levels 101+ only).

| Tier | Raw score | Raw cost | Wave-adj. score | Wave-adj. cost |
|---|---|---|---|---|
| original 1–100 | 0 | 0 | 0 | 0 |
| intermediate 101–500 | 37 | 38 | 24 | 16 |
| advanced 501–1000 | 35 | 38 | 39 | 38 |
| complex 1001–2500 | 148 | 166 | 81 | 94 |
| expert 2501–5000 | 190 | 231 | 135 | 139 |
| master 5001–7500 | 191 | 259 | 170 | 134 |
| endgame 7501–10000 | 154 | 235 | 160 | 157 |

Largest wave-adjusted score spikes (top 15 by ratio):

| Level | Wave | Board | Devices | score | Reference median | Ratio |
|---|---|---|---|---|---|---|
| 9955 | standard | 6x6 r5 c2 | 5 | 103 | 39.0 | 2.64 |
| 9315 | standard | 6x6 r5 c2 | 5 | 95 | 38.0 | 2.50 |
| 9945 | standard | 6x6 r4 c2 | 4 | 93 | 39.0 | 2.38 |
| 413 | standard | 6x6 r2 c2 | 2 | 92 | 39.0 | 2.36 |
| 624 | standard | 6x6 r4 c2 | 4 | 70 | 30.0 | 2.33 |
| 2425 | standard | 6x6 r4 c2 | 4 | 93 | 40.0 | 2.33 |
| 2865 | standard | 6x6 r3 c2 | 3 | 79 | 34.0 | 2.32 |
| 6173 | standard | 6x6 r3 c2 | 3 | 93 | 41.0 | 2.27 |
| 934 | standard | 6x6 r2 c2 | 2 | 74 | 33.0 | 2.24 |
| 4904 | standard | 6x6 r4 c2 | 4 | 84 | 38.0 | 2.21 |
| 9024 | standard | 6x6 r5 c2 | 5 | 92 | 42.0 | 2.19 |
| 5965 | standard | 6x6 r5 c2 | 5 | 85 | 39.0 | 2.18 |
| 5955 | standard | 6x6 r5 c2 | 5 | 85 | 39.0 | 2.18 |
| 9275 | standard | 6x6 r5 c2 | 5 | 87 | 40.0 | 2.17 |
| 6193 | standard | 6x6 r5 c2 | 5 | 89 | 41.0 | 2.17 |

Largest raw cost spikes (top 15 by ratio):

| Level | Wave | Board | Devices | cost | Reference median | Ratio |
|---|---|---|---|---|---|---|
| 2236 | challenging | 7x7 r3 c2 | 3 | 31 | 7.5 | 4.13 |
| 2490 | milestone | 7x7 r5 c2 | 5 | 30 | 8.5 | 3.53 |
| 2230 | milestone | 6x6 r4 c2 | 4 | 28 | 8.0 | 3.50 |
| 8220 | milestone | 7x7 r6 c3 | 6 | 31 | 9.0 | 3.44 |
| 3658 | hard | 7x7 r4 c2 | 4 | 29 | 8.5 | 3.41 |
| 5759 | expert | 7x7 r6 c2 | 6 | 32 | 10.0 | 3.20 |
| 1250 | milestone | 7x7 r4 c3 | 4 | 32 | 10.0 | 3.20 |
| 5516 | challenging | 7x7 r6 c2 | 6 | 27 | 8.5 | 3.18 |
| 329 | expert | 7x7 r5 c2 | 5 | 31 | 10.0 | 3.10 |
| 1087 | challenging | 7x7 r5 c2 | 5 | 31 | 10.0 | 3.10 |
| 6240 | milestone | 7x7 r6 c3 | 6 | 31 | 10.0 | 3.10 |
| 1970 | milestone | 7x7 r5 c3 | 5 | 31 | 10.0 | 3.10 |
| 1109 | expert | 6x6 r5 c2 | 5 | 26 | 8.5 | 3.06 |
| 7749 | expert | 7x7 r6 c3 | 6 | 29 | 9.5 | 3.05 |
| 4189 | expert | 7x7 r6 c2 | 6 | 32 | 10.5 | 3.05 |

### G9. Plateaus

A plateau is a run of ≥ 5 consecutive sectors whose sector mean stays within ±5 % of the run’s first sector (sectors 2–100, i.e. levels 101–10,000).

| Proxy | Levels | Sectors | Mean |
|---|---|---|---|
| stored solution taps | 101–800 | 7 | 15.20 |
| stored solution taps | 1101–2800 | 17 | 16.27 |
| stored solution taps | 2901–3800 | 9 | 16.59 |
| stored solution taps | 3901–6600 | 27 | 16.51 |
| stored solution taps | 6701–7700 | 10 | 16.76 |
| stored solution taps | 7801–10000 | 22 | 16.72 |
| score | 101–800 | 7 | 60.94 |
| score | 1101–2800 | 17 | 67.83 |
| score | 2901–3600 | 7 | 70.58 |
| score | 3701–5300 | 16 | 69.86 |
| score | 5401–8100 | 27 | 72.03 |
| score | 8201–9200 | 10 | 72.79 |
| score | 9201–9900 | 7 | 74.11 |
| circuit bits | 101–800 | 7 | 19.29 |
| circuit bits | 1101–2800 | 17 | 21.26 |
| circuit bits | 2901–3600 | 7 | 22.18 |
| circuit bits | 4301–5000 | 7 | 21.32 |
| circuit bits | 5801–6600 | 8 | 22.34 |
| circuit bits | 6901–7700 | 8 | 22.67 |
| circuit bits | 8301–9200 | 9 | 22.61 |
| circuit bits | 9401–10000 | 6 | 22.44 |
| devices | 501–1000 | 5 | 3.01 |
| devices | 1201–2000 | 8 | 3.19 |
| devices | 2001–2500 | 5 | 3.28 |
| devices | 2901–3600 | 7 | 3.51 |
| devices | 4201–4900 | 7 | 3.42 |
| devices | 5001–8100 | 31 | 3.78 |
| devices | 8201–9100 | 9 | 3.81 |
| devices | 9101–9900 | 8 | 3.88 |
| budget pressure | 101–1000 | 9 | 0.78 |
| budget pressure | 1001–10000 | 90 | 0.81 |

### G10. Repetitiveness

| Tier | Same size as previous | Same shape as previous | Same signature as previous | Longest same-shape run | Near-duplicate pairs in sector | Distinct shapes / sector (median) |
|---|---|---|---|---|---|---|
| original 1–100 | 96.0 % | 14.1 % | 1 | 7 | 17 / 4950 (0.3 %) | 15 |
| intermediate 101–500 | 34.8 % | 13.5 % | 0 | 4 | 36 / 19800 (0.2 %) | 13 |
| advanced 501–1000 | 35.7 % | 10.0 % | 0 | 3 | 44 / 24750 (0.2 %) | 16 |
| complex 1001–2500 | 33.3 % | 9.8 % | 0 | 3 | 43 / 74250 (0.1 %) | 24 |
| expert 2501–5000 | 31.7 % | 8.4 % | 0 | 4 | 58 / 123750 (0.0 %) | 23 |
| master 5001–7500 | 32.4 % | 7.5 % | 0 | 4 | 52 / 123750 (0.0 %) | 22 |
| endgame 7501–10000 | 31.6 % | 7.6 % | 0 | 3 | 58 / 123750 (0.0 %) | 23 |
| **all** | 33.0 % | 8.5 % | 1 | 7 | 308 / 495000 (0.1 %) | 23 |

### G11. Levels without a proven optimum

Stored solver status: 9863 proven optimal, 75 feasible (cost is an upper bound), 62 search budget exhausted (no solver answer; the stored witness is verified move by move, its optimality is **not** proven).

| Group | Levels | Stored taps | Board side | Devices |
|---|---|---|---|---|
| proven optimal | 9863 | 16.2 / 15 / 27 | 5.46 | 3.53 |
| feasible (upper bound) | 75 | 27.7 / 27 / 31.6 | 6.95 | 4.83 |
| budget exhausted | 62 | 27.2 / 27 / 31 | 6.40 | 4.34 |

Budget-exhausted levels:

| Level | Tier | Wave | Shape | Stored taps | Budget | Probe |
|---|---|---|---|---|---|---|
| 127 | intermediate | challenging | 6x6 r4 c2 | 25 | 28 | optimal 13 (1810 ms) |
| 237 | intermediate | challenging | 6x6 r3 c2 | 22 | 25 | optimal 15 (775 ms) |
| 390 | intermediate | milestone | 7x7 r5 c2 | 31 | 34 | unknown (3256 ms) |
| 479 | intermediate | expert | 7x7 r5 c2 | 29 | 32 | unknown (2897 ms) |
| 659 | advanced | expert | 6x6 r4 c2 | 26 | 29 | optimal 14 (606 ms) |
| 1318 | complex | hard | 6x6 r4 c2 | 25 | 28 | unknown (1954 ms) |
| 1547 | complex | challenging | 6x6 r3 c2 | 22 | 25 | unknown (2244 ms) |
| 1668 | complex | hard | 7x7 r5 c2 | 29 | 32 | optimal 13 (1027 ms) |
| 1697 | complex | challenging | 7x7 r4 c2 | 30 | 33 | unknown (3417 ms) |
| 1707 | complex | challenging | 7x7 r3 c2 | 31 | 34 | unknown (2859 ms) |
| 1840 | complex | milestone | 6x6 r5 c2 | 26 | 29 | unknown (1821 ms) |
| 1909 | complex | expert | 6x6 r3 c2 | 25 | 28 | unknown (1601 ms) |
| 2060 | complex | milestone | 6x6 r3 c2 | 28 | 31 | optimal 7 (413 ms) |
| 2398 | complex | hard | 7x7 r6 c2 | 29 | 32 | optimal 20 (2602 ms) |
| 2439 | complex | expert | 6x6 r3 c2 | 27 | 30 | unknown (1314 ms) |
| 2599 | expert | expert | 7x7 r4 c3 | 29 | 32 | unknown (2774 ms) |
| 2827 | expert | challenging | 6x6 r5 c2 | 26 | 29 | unknown (5815 ms) |
| 2838 | expert | hard | 6x6 r4 c2 | 26 | 29 | optimal 10 (3142 ms) |
| 3276 | expert | challenging | 6x6 r3 c2 | 23 | 26 | unknown (7323 ms) |
| 3280 | expert | milestone | 6x6 r3 c2 | 27 | 30 | unknown (6300 ms) |
| 3529 | expert | expert | 6x6 r3 c2 | 28 | 31 | unknown (3267 ms) |
| 3556 | expert | challenging | 7x7 r6 c2 | 31 | 34 | unknown (3135 ms) |
| 3567 | expert | challenging | 7x7 r4 c2 | 30 | 33 | unknown (2919 ms) |
| 3870 | expert | milestone | 7x7 r5 c2 | 31 | 34 | unknown (2795 ms) |
| 4055 | expert | standard | 6x6 r2 c2 | 21 | 24 | unknown (1863 ms) |
| 4120 | expert | milestone | 6x6 r3 c2 | 28 | 31 | optimal 8 (566 ms) |
| 4528 | expert | hard | 7x7 r4 c2 | 26 | 29 | unknown (1711 ms) |
| 4587 | expert | challenging | 6x6 r3 c2 | 23 | 26 | optimal 7 (943 ms) |
| 4907 | expert | challenging | 6x6 r5 c2 | 25 | 28 | optimal 12 (1390 ms) |
| 4989 | expert | expert | 6x6 r4 c2 | 27 | 30 | optimal 10 (968 ms) |
| 4999 | expert | expert | 6x6 r5 c2 | 26 | 29 | optimal 19 (1395 ms) |
| 5286 | master | challenging | 6x6 r4 c2 | 22 | 25 | unknown (1685 ms) |
| 5380 | master | milestone | 6x6 r5 c2 | 27 | 30 | optimal 12 (557 ms) |
| 5420 | master | milestone | 6x6 r5 c2 | 28 | 31 | unknown (1231 ms) |
| 5747 | master | challenging | 6x6 r3 c2 | 25 | 28 | optimal 12 (1166 ms) |
| 5789 | master | expert | 6x6 r5 c2 | 27 | 30 | unknown (1772 ms) |
| 5878 | master | hard | 7x7 r5 c2 | 31 | 34 | unknown (2989 ms) |
| 6196 | master | challenging | 7x7 r5 c2 | 31 | 34 | optimal 13 (1543 ms) |
| 6217 | master | challenging | 6x6 r3 c2 | 26 | 29 | optimal 6 (1849 ms) |
| 6368 | master | hard | 6x6 r3 c2 | 21 | 24 | unknown (2018 ms) |
| 6436 | master | challenging | 7x7 r5 c2 | 31 | 34 | unknown (4218 ms) |
| 6709 | master | expert | 7x7 r6 c2 | 32 | 35 | unknown (3425 ms) |
| 6729 | master | expert | 7x7 r6 c2 | 30 | 33 | unknown (3651 ms) |
| 6740 | master | milestone | 7x7 r6 c2 | 32 | 35 | unknown (4764 ms) |
| 7137 | master | challenging | 7x7 r4 c2 | 31 | 34 | unknown (3056 ms) |
| 7249 | master | expert | 7x7 r5 c2 | 28 | 31 | optimal 12 (2035 ms) |
| 7479 | master | expert | 6x6 r5 c2 | 27 | 30 | unknown (1997 ms) |
| 7569 | endgame | expert | 7x7 r6 c2 | 31 | 34 | optimal 19 (2625 ms) |
| 7599 | endgame | expert | 7x7 r6 c2 | 31 | 34 | unknown (8205 ms) |
| 7688 | endgame | hard | 6x6 r4 c2 | 26 | 29 | unknown (5784 ms) |
| 8009 | endgame | expert | 6x6 r5 c2 | 28 | 31 | unknown (3566 ms) |
| 8149 | endgame | expert | 6x6 r5 c2 | 26 | 29 | unknown (2071 ms) |
| 8538 | endgame | hard | 7x7 r6 c2 | 30 | 33 | unknown (3066 ms) |
| 8877 | endgame | challenging | 6x6 r3 c3 | 24 | 27 | unknown (1929 ms) |
| 8897 | endgame | challenging | 7x7 r5 c2 | 30 | 33 | unknown (2186 ms) |
| 8976 | endgame | challenging | 6x6 r5 c2 | 23 | 26 | optimal 16 (537 ms) |
| 8989 | endgame | expert | 6x6 r5 c2 | 27 | 30 | unknown (2187 ms) |
| 9418 | endgame | hard | 6x6 r4 c2 | 22 | 25 | optimal 12 (707 ms) |
| 9637 | endgame | challenging | 7x7 r5 c2 | 31 | 34 | unknown (4102 ms) |
| 9709 | endgame | expert | 6x6 r4 c2 | 26 | 29 | optimal 8 (1611 ms) |
| 9753 | endgame | standard | 6x6 r4 c2 | 22 | 25 | unknown (1762 ms) |
| 9837 | endgame | challenging | 7x7 r4 c3 | 29 | 32 | unknown (3145 ms) |

Audit probe (not written back): 137 non-proven levels re-solved with a cap of 1000000 nodes: feasible 22, optimal 74, unknown 41. Proven cheaper than the stored witness: 57 (127: 25→13, 160: 27→10, 237: 22→15, 289: 25→16, 349: 31→21, 370: 25→17, 530: 29→17, 590: 28→19, 630: 28→22, 659: 26→14, 780: 27→15, 949: 25→9, 960: 32→17, 1326: 30→21, 1647: 26→25, 1668: 29→13, 2060: 28→7, 2097: 29→22, 2398: 29→20, 2400: 25→15, 2559: 28→24, 2690: 26→23, 2838: 26→10, 3700: 28→18, 3790: 27→20, 3849: 29→21, 3920: 26→21, 4120: 28→8, 4159: 23→20, 4587: 23→7, 4660: 27→26, 4907: 25→12, 4989: 27→10, 4999: 26→19, 5380: 27→12, 5607: 27→19, 5747: 25→12, 6176: 31→13, 6196: 31→13, 6217: 26→6, 6240: 31→27, 6529: 32→17, 6577: 24→12, 7110: 26→20, 7249: 28→12, 7569: 31→19, 8000: 31→29, 8027: 31→19, 8039: 27→25, 8138: 25→20, 8289: 27→16, 8329: 32→30, 8899: 27→16, 8976: 23→16, 9229: 28→14, 9418: 22→12, 9709: 26→8). Total probe time 363 s.

### G12. Per sector (appendix)

| Sector | Levels | Taps mean | Pressure mean | Devices | Channels | Circuit bits | Score mean | Distinct shapes |
|---|---|---|---|---|---|---|---|---|
| WORLD 1 · SECTOR 1 | 1–100 | 13.9 | 0.76 | 3.26 | 1.65 | 18.7 | 61.0 | 15 |
| WORLD 1 · SECTOR 2 | 101–200 | 15.2 | 0.78 | 2.71 | 1.43 | 19.3 | 60.5 | 13 |
| WORLD 1 · SECTOR 3 | 201–300 | 15.2 | 0.78 | 2.70 | 1.42 | 19.4 | 60.4 | 12 |
| WORLD 1 · SECTOR 4 | 301–400 | 14.9 | 0.77 | 2.60 | 1.41 | 18.6 | 58.6 | 13 |
| WORLD 1 · SECTOR 5 | 401–500 | 15.5 | 0.78 | 2.64 | 1.45 | 19.1 | 60.9 | 13 |
| WORLD 2 · SECTOR 1 | 501–600 | 15.3 | 0.78 | 3.04 | 1.47 | 19.6 | 62.1 | 16 |
| WORLD 2 · SECTOR 2 | 601–700 | 15.1 | 0.79 | 2.98 | 1.50 | 19.0 | 61.2 | 16 |
| WORLD 2 · SECTOR 3 | 701–800 | 15.4 | 0.79 | 2.97 | 1.50 | 20.1 | 62.9 | 16 |
| WORLD 2 · SECTOR 4 | 801–900 | 16.0 | 0.80 | 3.04 | 1.58 | 20.8 | 64.9 | 17 |
| WORLD 2 · SECTOR 5 | 901–1000 | 15.4 | 0.79 | 3.04 | 1.47 | 19.8 | 62.8 | 16 |
| WORLD 3 · SECTOR 1 | 1001–1100 | 16.9 | 0.82 | 3.36 | 1.78 | 21.9 | 70.2 | 23 |
| WORLD 3 · SECTOR 2 | 1101–1200 | 16.5 | 0.81 | 3.34 | 1.75 | 21.5 | 68.7 | 23 |
| WORLD 3 · SECTOR 3 | 1201–1300 | 15.9 | 0.81 | 3.15 | 1.78 | 20.6 | 65.7 | 25 |
| WORLD 3 · SECTOR 4 | 1301–1400 | 16.2 | 0.81 | 3.17 | 1.76 | 20.9 | 67.0 | 24 |
| WORLD 3 · SECTOR 5 | 1401–1500 | 15.8 | 0.81 | 3.18 | 1.75 | 20.5 | 65.6 | 24 |
| WORLD 4 · SECTOR 1 | 1501–1600 | 16.6 | 0.82 | 3.19 | 1.79 | 21.4 | 68.3 | 24 |
| WORLD 4 · SECTOR 2 | 1601–1700 | 16.4 | 0.81 | 3.13 | 1.82 | 21.0 | 67.5 | 23 |
| WORLD 4 · SECTOR 3 | 1701–1800 | 16.8 | 0.81 | 3.26 | 1.78 | 21.2 | 69.1 | 25 |
| WORLD 4 · SECTOR 4 | 1801–1900 | 15.9 | 0.80 | 3.16 | 1.70 | 21.0 | 65.4 | 24 |
| WORLD 4 · SECTOR 5 | 1901–2000 | 16.1 | 0.81 | 3.27 | 1.69 | 20.9 | 66.8 | 21 |
| WORLD 5 · SECTOR 1 | 2001–2100 | 16.5 | 0.81 | 3.33 | 1.71 | 21.9 | 69.1 | 24 |
| WORLD 5 · SECTOR 2 | 2101–2200 | 15.9 | 0.81 | 3.31 | 1.74 | 20.7 | 66.7 | 24 |
| WORLD 5 · SECTOR 3 | 2201–2300 | 15.9 | 0.80 | 3.20 | 1.73 | 21.3 | 66.8 | 25 |
| WORLD 5 · SECTOR 4 | 2301–2400 | 16.1 | 0.81 | 3.28 | 1.73 | 21.0 | 67.2 | 23 |
| WORLD 5 · SECTOR 5 | 2401–2500 | 17.2 | 0.82 | 3.26 | 1.77 | 21.9 | 70.4 | 24 |
| WORLD 6 · SECTOR 1 | 2501–2600 | 16.4 | 0.81 | 3.63 | 1.80 | 22.1 | 70.3 | 24 |
| WORLD 6 · SECTOR 2 | 2601–2700 | 15.9 | 0.81 | 3.47 | 1.81 | 21.3 | 67.9 | 22 |
| WORLD 6 · SECTOR 3 | 2701–2800 | 16.4 | 0.81 | 3.54 | 1.86 | 22.3 | 70.6 | 22 |
| WORLD 6 · SECTOR 4 | 2801–2900 | 15.4 | 0.80 | 3.24 | 1.71 | 19.8 | 64.2 | 24 |
| WORLD 6 · SECTOR 5 | 2901–3000 | 16.7 | 0.82 | 3.58 | 1.86 | 22.7 | 70.9 | 23 |
| WORLD 7 · SECTOR 1 | 3001–3100 | 16.4 | 0.81 | 3.46 | 1.78 | 21.6 | 69.4 | 22 |
| WORLD 7 · SECTOR 2 | 3101–3200 | 16.7 | 0.82 | 3.58 | 1.81 | 22.1 | 70.9 | 24 |
| WORLD 7 · SECTOR 3 | 3201–3300 | 16.7 | 0.81 | 3.47 | 1.81 | 22.0 | 70.3 | 21 |
| WORLD 7 · SECTOR 4 | 3301–3400 | 16.5 | 0.81 | 3.49 | 1.82 | 22.5 | 70.7 | 24 |
| WORLD 7 · SECTOR 5 | 3401–3500 | 16.7 | 0.82 | 3.43 | 1.84 | 22.1 | 70.5 | 24 |
| WORLD 8 · SECTOR 1 | 3501–3600 | 16.9 | 0.81 | 3.55 | 1.80 | 22.2 | 71.4 | 21 |
| WORLD 8 · SECTOR 2 | 3601–3700 | 16.0 | 0.80 | 3.32 | 1.78 | 20.9 | 67.0 | 23 |
| WORLD 8 · SECTOR 3 | 3701–3800 | 16.6 | 0.82 | 3.44 | 1.80 | 21.5 | 69.8 | 23 |
| WORLD 8 · SECTOR 4 | 3801–3900 | 15.8 | 0.81 | 3.38 | 1.80 | 21.0 | 67.5 | 22 |
| WORLD 8 · SECTOR 5 | 3901–4000 | 16.6 | 0.81 | 3.60 | 1.75 | 22.4 | 70.8 | 22 |
| WORLD 9 · SECTOR 1 | 4001–4100 | 16.7 | 0.82 | 3.41 | 1.85 | 22.3 | 70.4 | 23 |
| WORLD 9 · SECTOR 2 | 4101–4200 | 16.6 | 0.81 | 3.67 | 1.76 | 22.8 | 70.8 | 24 |
| WORLD 9 · SECTOR 3 | 4201–4300 | 16.0 | 0.81 | 3.39 | 1.75 | 21.8 | 68.0 | 23 |
| WORLD 9 · SECTOR 4 | 4301–4400 | 16.1 | 0.82 | 3.29 | 1.78 | 21.1 | 67.4 | 24 |
| WORLD 9 · SECTOR 5 | 4401–4500 | 15.8 | 0.81 | 3.43 | 1.79 | 21.2 | 67.6 | 23 |
| WORLD 10 · SECTOR 1 | 4501–4600 | 16.0 | 0.81 | 3.37 | 1.84 | 20.4 | 67.3 | 24 |
| WORLD 10 · SECTOR 2 | 4601–4700 | 16.7 | 0.82 | 3.54 | 1.78 | 21.9 | 70.8 | 23 |
| WORLD 10 · SECTOR 3 | 4701–4800 | 16.2 | 0.81 | 3.40 | 1.84 | 21.4 | 68.8 | 23 |
| WORLD 10 · SECTOR 4 | 4801–4900 | 16.7 | 0.82 | 3.49 | 1.81 | 21.4 | 70.0 | 23 |
| WORLD 10 · SECTOR 5 | 4901–5000 | 16.7 | 0.82 | 3.57 | 1.82 | 21.9 | 70.8 | 25 |
| WORLD 11 · SECTOR 1 | 5001–5100 | 16.9 | 0.82 | 3.78 | 1.95 | 22.7 | 73.1 | 22 |
| WORLD 11 · SECTOR 2 | 5101–5200 | 16.8 | 0.82 | 3.75 | 1.93 | 22.6 | 72.3 | 23 |
| WORLD 11 · SECTOR 3 | 5201–5300 | 16.5 | 0.81 | 3.81 | 2.03 | 22.5 | 72.5 | 24 |
| WORLD 11 · SECTOR 4 | 5301–5400 | 17.2 | 0.82 | 3.89 | 1.95 | 23.4 | 74.7 | 22 |
| WORLD 11 · SECTOR 5 | 5401–5500 | 16.6 | 0.81 | 3.61 | 1.85 | 20.8 | 70.6 | 23 |
| WORLD 12 · SECTOR 1 | 5501–5600 | 17.0 | 0.82 | 3.77 | 1.94 | 23.1 | 73.1 | 22 |
| WORLD 12 · SECTOR 2 | 5601–5700 | 16.5 | 0.81 | 3.72 | 1.88 | 22.9 | 71.7 | 22 |
| WORLD 12 · SECTOR 3 | 5701–5800 | 16.2 | 0.81 | 3.73 | 1.89 | 21.6 | 70.4 | 23 |
| WORLD 12 · SECTOR 4 | 5801–5900 | 16.7 | 0.82 | 3.81 | 1.99 | 22.4 | 72.4 | 22 |
| WORLD 12 · SECTOR 5 | 5901–6000 | 17.0 | 0.82 | 3.96 | 1.90 | 22.1 | 73.6 | 23 |
| WORLD 13 · SECTOR 1 | 6001–6100 | 16.7 | 0.81 | 3.73 | 1.90 | 23.0 | 72.3 | 21 |
| WORLD 13 · SECTOR 2 | 6101–6200 | 16.3 | 0.81 | 3.76 | 1.91 | 22.4 | 71.4 | 22 |
| WORLD 13 · SECTOR 3 | 6201–6300 | 16.1 | 0.81 | 3.72 | 2.04 | 21.9 | 70.5 | 22 |
| WORLD 13 · SECTOR 4 | 6301–6400 | 16.1 | 0.81 | 3.72 | 1.99 | 21.3 | 70.4 | 21 |
| WORLD 13 · SECTOR 5 | 6401–6500 | 16.9 | 0.82 | 3.88 | 1.93 | 22.8 | 73.6 | 21 |
| WORLD 14 · SECTOR 1 | 6501–6600 | 16.4 | 0.81 | 3.73 | 1.94 | 22.8 | 71.7 | 22 |
| WORLD 14 · SECTOR 2 | 6601–6700 | 15.7 | 0.81 | 3.72 | 1.89 | 21.0 | 68.6 | 22 |
| WORLD 14 · SECTOR 3 | 6701–6800 | 16.9 | 0.82 | 3.81 | 1.92 | 22.1 | 72.8 | 23 |
| WORLD 14 · SECTOR 4 | 6801–6900 | 16.5 | 0.81 | 3.82 | 1.83 | 22.0 | 71.3 | 22 |
| WORLD 14 · SECTOR 5 | 6901–7000 | 16.7 | 0.82 | 3.75 | 1.95 | 22.9 | 73.0 | 22 |
| WORLD 15 · SECTOR 1 | 7001–7100 | 16.9 | 0.82 | 3.78 | 1.93 | 22.6 | 72.4 | 19 |
| WORLD 15 · SECTOR 2 | 7101–7200 | 16.9 | 0.81 | 3.68 | 1.90 | 23.4 | 73.1 | 22 |
| WORLD 15 · SECTOR 3 | 7201–7300 | 16.5 | 0.81 | 3.69 | 1.90 | 22.2 | 70.9 | 22 |
| WORLD 15 · SECTOR 4 | 7301–7400 | 16.4 | 0.81 | 3.82 | 1.81 | 22.3 | 71.3 | 23 |
| WORLD 15 · SECTOR 5 | 7401–7500 | 17.2 | 0.82 | 3.80 | 1.85 | 22.3 | 72.9 | 22 |
| WORLD 16 · SECTOR 1 | 7501–7600 | 16.6 | 0.81 | 3.90 | 2.16 | 23.3 | 73.3 | 21 |
| WORLD 16 · SECTOR 2 | 7601–7700 | 17.0 | 0.81 | 3.82 | 2.12 | 22.4 | 73.8 | 23 |
| WORLD 16 · SECTOR 3 | 7701–7800 | 15.9 | 0.81 | 3.74 | 2.08 | 21.2 | 70.3 | 23 |
| WORLD 16 · SECTOR 4 | 7801–7900 | 16.7 | 0.82 | 3.77 | 2.13 | 22.2 | 72.7 | 24 |
| WORLD 16 · SECTOR 5 | 7901–8000 | 16.6 | 0.81 | 3.80 | 2.08 | 22.9 | 72.5 | 22 |
| WORLD 17 · SECTOR 1 | 8001–8100 | 16.9 | 0.82 | 3.86 | 2.11 | 22.9 | 74.1 | 24 |
| WORLD 17 · SECTOR 2 | 8101–8200 | 17.5 | 0.83 | 4.05 | 2.10 | 24.5 | 77.2 | 23 |
| WORLD 17 · SECTOR 3 | 8201–8300 | 15.9 | 0.81 | 3.74 | 2.07 | 21.7 | 70.9 | 23 |
| WORLD 17 · SECTOR 4 | 8301–8400 | 16.8 | 0.82 | 3.83 | 2.06 | 22.4 | 73.3 | 23 |
| WORLD 17 · SECTOR 5 | 8401–8500 | 16.4 | 0.81 | 3.83 | 2.05 | 22.4 | 72.2 | 24 |
| WORLD 18 · SECTOR 1 | 8501–8600 | 16.7 | 0.82 | 3.77 | 2.17 | 22.3 | 73.0 | 22 |
| WORLD 18 · SECTOR 2 | 8601–8700 | 16.6 | 0.81 | 3.87 | 2.11 | 23.2 | 73.6 | 23 |
| WORLD 18 · SECTOR 3 | 8701–8800 | 17.2 | 0.82 | 3.76 | 2.09 | 22.8 | 74.0 | 24 |
| WORLD 18 · SECTOR 4 | 8801–8900 | 16.3 | 0.81 | 3.75 | 2.11 | 22.4 | 71.4 | 22 |
| WORLD 18 · SECTOR 5 | 8901–9000 | 16.3 | 0.81 | 3.82 | 2.11 | 22.0 | 71.7 | 23 |
| WORLD 19 · SECTOR 1 | 9001–9100 | 16.7 | 0.81 | 3.91 | 2.04 | 22.9 | 73.5 | 24 |
| WORLD 19 · SECTOR 2 | 9101–9200 | 16.8 | 0.81 | 3.93 | 2.08 | 23.1 | 74.2 | 24 |
| WORLD 19 · SECTOR 3 | 9201–9300 | 17.4 | 0.82 | 3.89 | 2.10 | 23.6 | 75.5 | 24 |
| WORLD 19 · SECTOR 4 | 9301–9400 | 17.3 | 0.82 | 3.84 | 2.14 | 23.4 | 75.3 | 21 |
| WORLD 19 · SECTOR 5 | 9401–9500 | 16.6 | 0.81 | 3.93 | 2.17 | 22.5 | 74.1 | 23 |
| WORLD 20 · SECTOR 1 | 9501–9600 | 16.7 | 0.82 | 3.91 | 2.11 | 23.5 | 74.0 | 23 |
| WORLD 20 · SECTOR 2 | 9601–9700 | 16.5 | 0.81 | 3.85 | 2.08 | 22.1 | 72.7 | 24 |
| WORLD 20 · SECTOR 3 | 9701–9800 | 16.8 | 0.82 | 3.87 | 2.08 | 22.1 | 73.2 | 23 |
| WORLD 20 · SECTOR 4 | 9801–9900 | 16.9 | 0.82 | 3.85 | 2.15 | 23.0 | 74.0 | 22 |
| WORLD 20 · SECTOR 5 | 9901–10000 | 16.2 | 0.81 | 3.69 | 2.02 | 21.4 | 70.0 | 22 |

<!-- audit:generated:end -->
