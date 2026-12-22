# Phase 18F — Final compliance

Reconciliation of `docs/PHASE18F_MASTER_BRIEF.md` (unmodified) against
`docs/PHASE18F_REQUIREMENTS_MATRIX.md`. The counts are generated from the
matrix by `build/phase18f/tools/compliance_counts.py`, not typed by hand.

- **Code:** last code commit `51bf40d`, on branch
  `feature/phase-18-premium-quality`, from `37641f6`.
- **Not pushed, not merged.** Phase 19 has not started.
- **Evidence:** every result comes from host tests or the Pixel 10
  API 37 emulator (`emulator-5554`). Nothing ran on the owner's phone.

## 1. Exact counts

182 requirements.

| Status | Count |
|---|---|
| COMPLETE | 62 |
| TESTED | 89 |
| VISUALLY VERIFIED | 29 |
| IMPLEMENTED (not verified) | 1 |
| BLOCKED | 1 |
| IN PROGRESS | 0 |
| NOT STARTED | 0 |
| FAILED | 0 |
| NOT APPLICABLE | 0 |

- **180 of 182** are complete, tested or visually verified.
- **48 of those 180** carry a written caveat in the matrix's "Outstanding
  issues" column. Most say what was checked only on the emulator or by
  tests rather than on screen.

| Priority | Total | COMPLETE | TESTED | VISUALLY VERIFIED | IMPLEMENTED | BLOCKED |
|---|---|---|---|---|---|---|
| P0 | 64 | 31 | 31 | 2 | 0 | 0 |
| P1 | 109 | 27 | 53 | 27 | 1 | 1 |
| P2 | 9 | 4 | 5 | 0 | 0 | 0 |

**Every P0 requirement is complete, tested or visually verified.**

## 2. Not fully met

### 18F-VIC-013 (P1): IMPLEMENTED

The requirement is that Ohmi in the victory is visible, reacts, is not
awkwardly cropped and stays outside the interaction path.

- **Met:** Ohmi is visible, reacts with an emote, a halo in the moment's
  accent and a hop scaled to the win, and stays outside the interaction
  path.
- **Not met:** "not awkwardly cropped". Ohmi keeps the 18B staging,
  peeking over the panel's top-left edge.
- **Why:** a full-body staging does not fit beside the ribbon at 360–412
  dp, and it needs a design pass or new approved art (KNOWN_ISSUES).

### 18F-REC-006 (P1): BLOCKED

The requirement is real 30/60 fps capture at 1080p where feasible.

- Final clips are 570×1280 in a 30 fps container.
- Measured distinct frames peak at 19 per second; no one-second window
  reaches 25.
- Real 30 fps capture needs the phone, which this phase forbids.
- No frame was interpolated. F-16 was corrected after the final
  measurement.

## 3. Self-review passes (REVIEW-002)

### 1. Technical

- **Scan of the 18F diff** (69 Dart files): no file reaches 400 lines.
  There is no `print`, no hex colour outside `lib/app/theme`, no bare
  `catch` and no TODO.
- **Pure-Dart boundary:** the pure modules import no Flutter. The three
  `dart:ui` imports are in the rendering layer `lib/game/board`.
- **Gates at `51bf40d`:**
  - format: 0 of 708 files changed
  - analyze: clean
  - tests: 1,831 passed, 0 failed, 0 skipped
  - campaign: reproducible
- **Independent code review** (separate agent) of economy, save,
  progression and QA: APPROVE. No CRITICAL, HIGH or MEDIUM finding; three
  LOW notes are recorded in KNOWN_ISSUES.

### 2. Art and game feel

- **Footage checked:** every final clip and the showcase, through contact
  sheets.
- **Reward-screen pass on the emulator:** Journey, Spin, POWER CHARGE,
  Store, Devices and Looks live. Short of coins and the Sector, World and
  Campaign Complete scenes as host renders.
- **Found and fixed:** the Journey counter moved before the coins landed
  (F-21, `51bf40d`, with a test, verified on the emulator).
- **Left open:** the victory Ohmi staging, which needs art, and the higher
  peak frame cost on multi-network moves (phone check).

### 3. Player experience

- The 16 questions are answered from the footage (REPORT, "Player
  self-review").
- Refinements from it: `0a61095`, `7e4e791`, `51bf40d`.
- Two answers are "partly", both about Ohmi, both bound to approved art.

## 4. Hard constraints

| Constraint | Result |
|---|---|
| Never touch the owner's phone | Every `adb` call used `-s emulator-5554`. The `97dc1f89` commands are only printed (REPORT §W, DEVICE_CHECKLIST). |
| v11 save compatibility | `_v11ToV12` migration with tests. Emulator in-place upgrade from b03d404 over the 18E reset save kept level, coins, lives, settings, Journey and events (QA §7). |
| Private-reset protections, no double rewards | `rewardedStars` and `rewardBaseline` are unchanged. Live, only unpaid stars paid and a fully paid level paid 0. The independent review confirmed it. |
| No public reset, no maintenance tools in release | The release `libapp.so` contains no RESET CAMPAIGN, RESTORE ORIGINAL SAVE, QA or dev-ad strings (QA §4). |
| Simulated ads only in QA | The release has no dev-ad strings. The QA build labels them "QA BUILD · SIMULATED VIDEOS · NOT REAL ADS". |
| No push, merge or Phase 19 | Local commits only. |
| No large media or APKs committed | Videos, APKs and the ZIP live under `build/` (gitignored). |
| `android/app/build.gradle.kts` (owner's label change) and `design-references/` | Never staged. |
| No paid services or purchased assets | Nothing bought, and no paid service used. 18F adds no image asset. Its new assets are original audio from `tool/audio/generate_sfx_18f.py`, each recorded in `docs/ASSET_INVENTORY.md`. |

**Residual risk to know (PRES-010).** This is not new in 18F. A save that
cannot be read at all and has no readable backup is quarantined (never
deleted), and then a new player starts. That is the Phase 4 design. 18F
added no new failure mode: the v12 step only adds a section, and migration
failures raise errors instead of resetting.

## 5. Deliverables

| Brief | Where |
|---|---|
| §23 recordings | `build/evidence/phase18f/`: `showcase/` (3:53 plus listening copy), `fresh_player_final/` (13:05 continuous), `after_final/`, `before/`, `showcase_final/`, `MANIFEST.md/.json`, `contact_sheets/`, `audio/` |
| §24 APKs | `build/evidence/phase18f/final/`: `snap_circuit_phase18f_51bf40d_release.apk` (SHA-256 `837236dd…1620db0`) and `…_QA_profile_isolated.apk` (`bd8bc496…df41866`) |
| §25 documents | REPORT, GAME_FEEL_AUDIT, PROGRESS, ELECTRICITY, LIVING_WORLD, OVERCHARGE_ECONOMY, AUDIO, PERFORMANCE, QA, DEVICE_CHECKLIST, plus DECISIONS, KNOWN_ISSUES and this file |
| §25 review archive | `build/evidence/phase18f/SnapCircuit_18F_Review.zip` |
| §26 self-review | REPORT, "Player self-review" |
| §27 final response | REPORT §A–§Z |

## 6. Waiting on the owner

1. **OVERCHARGE booster grants:** Proposal B (recommended), A, or none
   (F-08, OVERCHARGE_ECONOMY).
2. **Phone checks:** DEVICE_CHECKLIST, which covers feel, sound, haptics,
   frame rate, the upgrade on the real save and optionally a 30 fps
   recording.
3. **Ohmi art:** approval for more Ohmi poses and a victory staging.
