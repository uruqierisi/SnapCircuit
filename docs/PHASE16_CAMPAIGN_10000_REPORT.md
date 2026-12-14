# Phase 16 Report: 10,000-Level Campaign (D-070)

_Owner expansion brief, delivered 2026-12-14 on
`feature/post-5.5-commercial-development`. Commits `2595556`, `6b150b1`,
`8467026`, `4950c8d` and the closing commit._

## 1. Result

| Requirement | Status | Evidence |
|---|---|---|
| Exactly 10,000 levels, unique ids `c001`–`c10000` | ✅ | `campaign_10000_assets_test.dart` |
| Levels 1–100 byte-identical | ✅ | FNV-1a fingerprint in that test; `campaign_v1.json` last changed in `cf19217` (Phase 3) |
| Every level validated independently | ✅ 10,000 PASS | `docs/CAMPAIGN_VALIDATION_10000_REPORT.md` |
| No duplicates (rotation, reflection, channel relabelling, decoys) | ✅ 10,000 unique fingerprints | same report |
| Deterministic, resumable generation | ✅ segments 2, 30, 65, 66, 99 and 100 rebuild identically | `build/evidence/phase16/determinism_*.log` |
| Saves preserved; 100 → 101 | ✅ | `campaign_10000_save_test.dart`; emulator |
| No historical rewards or celebrations replayed | ✅ | `milestones_10000_test.dart` |
| Lazy, segmented loading | ✅ at most 500 levels in memory | `campaign_loader_test.dart`; emulator logs |
| Scalable map, worlds and milestones | ✅ | `map_10000_test.dart`; `CAMPAIGN_WORLD_PROGRESSION.md` |
| Boosters on advanced levels | ✅ 12 representative levels | `boosters_10000_test.dart` |
| Economy audit at 100 to 10,000 | ✅ reported, nothing changed | `LONG_TERM_ECONOMY_REPORT.md` |
| Emulator gameplay on advanced levels | ✅ 101, 2101, 5001, 7501, 10000 won by real taps | `integration_test/phase16_campaign_test.dart` |

## 2. Validation figures (measured)

- 10,000 levels checked in 341 s. On the start board the solver proved
  the optimal cost for 9,863 (98.6 %) and found a feasible solution for
  75. On 62 levels its budget ran out without an answer. Those 62 are
  still proven solvable by their stored solution, verified move by move.
  Budget exhaustion is never read as unsolvable.
- Booster path: a hint-budget solve from a played state takes a median
  of 0.2 ms, p95 76.9 ms and max 337.5 ms on the host. It runs off the UI
  thread, and the stored witness is the fallback.
- Generation: 9,900 levels from 357,469 seeds in 5,502 s. 41 candidates
  were rejected as duplicates or near-duplicates. No level needed the
  relaxed fallback variant.

## 3. Difficulty (measured, `CAMPAIGN_DIFFICULTY_DISTRIBUTION.md`)

- Average receivers rise by tier: 2.7, 3.0, 3.2, 3.5, 3.8, 3.8.
  Three-channel boards appear from the complex tier and reach 734 of
  2,500 in the endgame.
- The 10-level wave works: average cost per wave is relaxed 8.3, standard
  12.1, challenging 19.6, hard 20.6, expert 24.8 and milestone 26.6. Each
  sector opens with a breather.
- **Finding:** average solution cost rises only from 15.2 (intermediate)
  to 16.7 (endgame). Board cost bands are capped (7×7 at 32 taps), so
  late-game difficulty comes from receivers, channels and crossings, not
  longer solutions. This is deliberate under the "no boards enlarged by
  level number" rule. If the owner wants a steeper late game, a future
  spec version can raise pressure for *unshipped* segments only.
- No cliff at level 100. Levels 91–100 were expert; 101–110 run through a
  full relaxed-to-milestone wave.

## 4. Performance (measured)

| Item | Value | Where |
|---|---|---|
| Release APK | 54,462,111 B (100 levels, `9d1e727`) → 57,140,989 B (+2.68 MB) | `build/evidence/phase16/apk_size.txt` |
| Level data in the APK | 13,885 B → 1,313,137 B compressed (11.2 MiB uncompressed) | same |
| Segment parse and validate | median 9.6 ms, p95 14.3 ms, max 27.1 ms (host) | `measure.txt` |
| Save with all 10,000 completed | 97.3 KiB, decode 14.4 ms (host) | same |
| Progress view over 10,000 levels | 3.0 ms (host; was 12.7 ms before the id-parse fix) | same |
| Emulator, launch to Home | 1.9–2.4 s (debug build, isolated profile) | `drive_full.log` |
| Emulator, tap Play to board | 77–680 ms (debug; first-segment load included) | same |
| Segments resident during play | segment 1 + the level's segment | same |

The rest of the APK growth (about 1.38 MB) is Phases 12–13 code added
after the demo build. Host RSS figures in `measure.txt` are indicative
only, because the VM heap grows with parse garbage. The guaranteed bound
is the cache limit: segment 1 plus at most 4 others.

## 5. Changes beyond the brief's defaults

- The progress view and the celebration gate rebuild only when progress
  changes, not on every move.
- Level-id parsing no longer uses a RegExp (hot path over 10,000 ids).
- The last level's victory button reads **DONE** instead of NEXT LEVEL.
  It already returned home; the label was wrong at the end of the
  original 100-level campaign too.

## 6. Owner decisions (not applied)

1. Late-game coin accumulation (median 429,260 coins for the expert
   archetype at 10,000). A cosmetic coin sink is proposed in
   `LONG_TERM_ECONOMY_REPORT.md`.
2. Late-game difficulty slope (§3). Change only for unshipped segments.

## 7. Incidents

- The background generation shell was stopped once for low system
  memory. The `dart` process survived. A resumed second process briefly
  ran alongside it and built segments 65–66 twice, writing identical
  content. It was killed, and both segments were re-checked for
  determinism and validated. No progress was lost.
