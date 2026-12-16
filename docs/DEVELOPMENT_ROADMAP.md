# SNAP CIRCUIT — Development Roadmap

_Source: GDD v1.0 §43–44. Status labels: COMPLETED · VERIFIED · IN PROGRESS ·
PENDING · BLOCKED · REQUIRES APPROVAL. One local commit per validated phase,
created after owner approval (D-036)._

| Phase | Scope | Status |
|---|---|---|
| 0 | Environment, foundation, branding, design system | COMPLETED (`d7df032`, `78314f2`) |
| 1 | GDD, TDD, roadmap, test strategy, decisions | COMPLETED (`06bee1b`) |
| 2 | Pure Dart circuit engine | COMPLETED (`06bee1b`) |
| 3 | Level format, solver, generator, 100-level campaign | COMPLETED / VERIFIED |
| 4 | Game session state machine, persistence, resume | COMPLETED / VERIFIED |
| 5 | Flame board and core gameplay (resolves U-4) | COMPLETED / VERIFIED on emulator; awaiting owner visual review |
| 5.5 | Production integration of the approved Signature design: splash, menu, map, collection, HUD, dialogs, settings, About (D-055) | IMPLEMENTED on `feature/phase-5.5-production-design`; awaiting owner review and merge |
| 5.5 review | Approved by the owner on an OPPO A72 | APPROVED (D-056) |
| 6 | Five boosters, rapid-tap audio optimisation, `lib/services` coverage | COMPLETED (hardware timing pending) |
| 7 | Home Hub, bottom navigation, improved Level Map | COMPLETED (D-058) |
| 8 | Economy audit and simulation, Energy Store (coins), Player Profile, Device Collection | COMPLETED (D-059) |
| 9 | Daily Rewards, Daily Challenges, Voltage Streak | COMPLETED (D-061) |
| 10 | Event framework, Power Reactor, Energy Crates | COMPLETED (D-063) |
| 11 | Ads abstraction (test ids and dev fake only), consent architecture | COMPLETED (D-064; no live SDK, owner actions listed) |
| 11.5 | Milestone celebrations: device and sector unlocks, events, campaign (owner request 2026-12-13) | COMPLETED |
| 11.6 | Internet required to play (owner decision D-067); advertising deferred (D-068) | COMPLETED |
| 12 | IAP infrastructure (sandbox/test only) | COMPLETED |
| 13 | Privacy-conscious analytics interface (external telemetry off) | COMPLETED |
| 16 | 10,000-level campaign (owner expansion, 2026-12-13); runs before 14–15 | COMPLETED |
| 14 | Production QA and performance | COMPLETED |
| 15 | Release preparation (no publishing) | COMPLETED |
| 17 | Premium commercial experience (owner brief, D-072) | PARTIAL — see checkpoints below |
| 18 | Final premium commercial quality overhaul (owner prompt, D-074, D-075) | IMPLEMENTED on the emulator, awaiting owner visual acceptance — see checkpoints below |

### Phase 17 checkpoints (owner brief §23, plus §26)

| Checkpoint | Scope | Status |
|---|---|---|
| 17.0 | Current-state audit and physical-device baseline | Audit done (baseline 956 tests green at `0b68a62`); OPPO not connected, hardware checks pending |
| 17.1 | Art direction and original asset system | DONE within the no-spend rule: `docs/PHASE17_ART_DIRECTION.md` (direction, honest gaps, asset production specification). Hand-painted illustration needs a funded artist (owner decision) |
| 17.2 | Startup and living Home environment | DONE: animated lab (D-060), cinematic startup (D-062, kept), Journey card, Spin entry, PLAY shine, equipped frame on the badge |
| 17.3 | Gameplay animation and game feel | DONE: lift and shadow, snap flash, crackle, charging tray rim, ambient backdrop (D-073) |
| 17.4 | Victory, reward and transition overhaul | DONE: CIRCUIT COMPLETE, prestige, victory effects, Journey coin flight with rolling counter, staged crate opening |
| 17.5 | Journey Rewards and progression | DONE (domain, save v9, screen, Home card, tests) |
| 17.6 | Daily Power Spin | DONE (domain, wheel, published odds, tests) |
| 17.7 | Events, profile and achievements | DONE: Profile player card, 8 achievements with medals, emblems, record book; event cards with depth, flowing bar, bobbing ready crates |
| 17.8 | Device Collection Albums (+ §26 Expanded Device Universe) | DONE (Original and World series, NEW markers and tab badge, 20 devices, board variants) |
| 17.9 | Cosmetics, Shop and Power Deals | DONE: Looks shop with 48 approved coin-only items, save v10 (D-073); Power Deals in the isolated test store |
| 17.10 | Audio, haptics and performance | DONE on the emulator: device voices, crate chime and haptic on the burst, profile-mode perf against the baseline; OPPO pending (not connected) |
| 17.11 | Regression testing and commercial review | DONE on the emulator (`docs/PHASE17_PREMIUM_COMMERCIAL_EXPERIENCE_REPORT.md`, `docs/PHASE17_CONTINUATION_REPORT.md`); OPPO pending |
| §19 | Difficulty progression review | DONE (analysis only, `docs/PHASE17_DIFFICULTY_AUDIT.md`) |

### Phase 18 checkpoints (owner master prompt, AI-assisted art approved)

| Checkpoint | Scope | Status |
|---|---|---|
| 18.1 | Visual audit, baseline, art direction | DONE: Phase 17 baseline captures, three studies, Study C chosen (`docs/PHASE18_ART_DIRECTION.md`) |
| 18.2 | Living Home | DONE: floating island, Ohmi with code-drawn eyes, progression buildings, day/night, reduced motion still |
| 18.3 | Device redesign | DONE: 31 illustrated devices with code-driven off/powered/activation/fault states; readable on 7×7 |
| 18.4 | Gameplay feel | DONE within Phase 17 feel: illustrated devices pop on, hover, hum, breathe and flash on faults; edge ports kept clear |
| 18.5 | Victory and celebrations | DONE: Ohmi cheers and worries; illustrated art per milestone kind; queue and save-before-show unchanged |
| 18.6 | Store and rewards | DONE: illustrated boosters, crates, lives refill, daily gift; prices, odds and rewards unchanged |
| 18.7 | Worlds, map, campaign audit | DONE: world islands on map and picker; recommendations only (`docs/PHASE18_CAMPAIGN_RECOMMENDATIONS.md`) |
| 18.8 | Sound | DONE: optional original music with its own switch (D-075) |
| 18.9 | OPPO A72 QA | IN PROGRESS: startup, memory, stability and recordings 2–6, 15 done (2026-12-15); recordings 1, 7–14 and frame timing pending (phone disconnected) |
| 18.10 | Final quality review | DONE: `docs/PHASE18_FINAL_QUALITY_REVIEW.md`; owner decides acceptance |
| 18.11 | Game feel and emotional polish | DONE on host renders and tests (D-077, `docs/PHASE18_FINAL_REFINEMENT_REPORT.md`); emulator recordings and hardware timing pending; owner visual acceptance pending |

Final verification (§24) also covers §26: devices render in every state,
levels 1–100 keep their looks, campaign integrity and save compatibility.

Phases 6–15 follow the owner's Master Autonomous Development Prompt (D-056),
which supersedes the old Phase 6–12 list below the table. The old acceptance
criteria remain as guidance where the scope is unchanged.

## Acceptance criteria per phase

**Phase 2 — circuit engine**
- [x] Pure Dart, no Flutter/Flame/dart:ui imports (enforced by test).
- [x] Directions, masks, tiles, rotation (4 turns = identity, symmetric tiles).
- [x] Board, terminals, puzzle validation with typed issues.
- [x] Reciprocal connectivity, cycles, branches, T, cross, empty, locked.
- [x] Multiple sources/receivers, channel purity (powered / conflicted / wrongChannel).
- [x] Win condition (required receivers only, dangling ports allowed, any valid solution).
- [x] Deterministic analysis and flow depth. Seeded property tests. Line coverage ≥ 90 %.

**Phase 3:** all 100 levels load and are solver-verified with witnesses. Generation
is deterministic. Invalid levels are rejected. No solved starts outside the tutorials.
Validation report generated.
- [x] Schema v1, strict codec with JSON-path errors, validator, campaign loader (D-038).
- [x] General solver: optimal, feasible, unsolvable or unknown, never claiming
  optimality without proof. Background isolate (D-039).
- [x] Seeded mulberry32 generator, reproducible (`generate --check` byte-identical).
- [x] 10 handcrafted levels plus 90 generated (9 curated milestones). Exactly 100
  levels, all costs proven minimal.
- [x] Budgets and stars never below a verified solution (D-040).
- [x] `tool/validate_campaign.dart` PASS. `docs/CAMPAIGN_VALIDATION_REPORT.md` holds
  measured timings.

**Phase 4:** save/resume round-trips. No duplicate rewards or deductions. No illegal
transitions. Final-move win. Interrupt-safe writes. Migration fixtures.
- [x] `GameSession` with typed rejections for every illegal command. Win is checked
  before out-of-moves, so a final-move win counts (D-042).
- [x] `PlayerState` settles exactly once: duplicate settles are refused, and
  wallet ids are deduplicated (D-043).
- [x] Atomic save with backup and quarantine. Crash points are simulated in tests
  and verified on the emulator (D-041).
- [x] Save v1 fixture plus migration-chain tests. Resume after restart is tested
  through `PlayerController`.

**Phase 5:** levels playable on device. Logical and visual state agree. Smooth
rotation. 3×3–7×7 layouts. U-4 fixed and its test un-skipped.
- [x] All of the above verified on the emulator (`docs/PHASE5_REVIEW.md`).
- [ ] 60 FPS on a physical device (not available; emulator raster floor ≈ 15 ms).

**Phase 5.1 (visual overhaul, owner request):**
- [x] Premium art direction with two treatments compared (D-048).
- [x] No clipping on any level or viewport (D-049).
- [x] Compact HUD, contextual tutorial, victory and failure sequences, reserved
  booster region (D-050, D-051).
- [x] Verified on the emulator (`docs/PHASE5_1_VISUAL_OVERHAUL_REPORT.md`).
- [ ] Physical-device frame timing.

**Old Phase 6 (now 7):** attribution on splash, menu, About (link), Credits. Both themes. Navigation
and adaptive layouts work. V5 comparison report.

**Old Phase 7 (now 6 and 8):** central economy values. Five boosters. Balance never negative. Exactly-once
transactions. Shuffle is always solvable. Offline regeneration.

**Phase 8:** daily rewards claim once. Daily challenge works offline and
deterministically. Collection persists. Clock limitations documented.

**Phase 9:** consistent original art and audio with licences recorded. Smooth
performance. Preferences respected. Gameplay video captured.

**Phase 10:** no ads during play. Frequency caps tested. Rewards applied once.
Failures handled. No production ids.

**Phase 11:** all levels validated. No critical defects. Measured performance report.
Balancing log.

**Phase 12:** release configs, store material, privacy and licence docs, release checklist.
No publishing, account purchases or signing secrets.

## Quality gate (every phase)

Format, analyze (no issues), all tests, integration test where relevant, visual
inspection where relevant, diff review, independent review pass, docs updated,
limitations and independent decisions recorded, phase report.
