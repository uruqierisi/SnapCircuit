# Phase 18F — Requirements traceability matrix

Source: `docs/PHASE18F_MASTER_BRIEF.md` (authoritative, unmodified).
Every actionable requirement of the brief has one row; compound
requirements are split into independently verifiable rows. IDs are
prefixed `18F-`. Allowed statuses: NOT STARTED, IN PROGRESS, IMPLEMENTED,
TESTED, VISUALLY VERIFIED, COMPLETE, BLOCKED, FAILED, NOT APPLICABLE.


## Summary

Total requirements: 182

- COMPLETE: 8
- IMPLEMENTED: 1
- IN PROGRESS: 1
- NOT STARTED: 165
- TESTED: 7

## Matrix

| Requirement ID | Brief § | Exact requirement | Priority | Status | Implementation files | Automated test evidence | Runtime evidence | Visual verification | Outstanding issues | Commit |
|---|---|---|---|---|---|---|---|---|---|---|
| 18F-GEN-001 | 1 | Verify baseline assumptions (10,000 levels, 20 worlds, 5 sectors, 8 identities, save v11, ~1,688 tests) against the repository | P1 | COMPLETE | docs/PHASE18F_PROGRESS.md | — | levels 10000 (campaign check), save v11, 1688 tests at 37641f6 | — | — | — |
| 18F-GEN-002 | 1 | Inspect Phase 18E showcase evidence (showcase mp4, listening copy, MANIFEST, contact sheets, captioned) | P2 | COMPLETE | — | — | manifest + contact sheets + l52 frames inspected | — | — | — |
| 18F-GEN-003 | 3 | Use explicit emulator serials for every ADB operation; never target a physical device | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-GEN-004 | 3 | Never connect to, install on or modify the owner's OPPO / personal app / save | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-GEN-005 | 3 | Maintain docs/PHASE18F_PROGRESS.md (completed, active, remaining, files, tests, evidence, decisions, limitations) | P1 | IN PROGRESS | docs/PHASE18F_PROGRESS.md | — | — | — | — | — |
| 18F-GEN-006 | 3 | Handle memory pressure by serialising work; never kill unrelated processes; never disable OS protections | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-GEN-007 | 3 | Never fabricate evidence, measurements, screenshots, test results or functionality | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-PRES-001 | 4 | Preserve application id com.elevateurbox.snapcircuit | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-PRES-002 | 4 | Preserve application label "Snap Circuit" and icon | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-PRES-003 | 4 | Preserve signing compatibility with the b03d404 release | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-PRES-004 | 4 | Preserve campaign IDs, progression and level solutions (no regeneration) | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-PRES-005 | 4 | Preserve existing saves: coins, boosters, lives+timers, purchases, Journey claims, event progress, daily, Power Spin, POWER CHARGE, cosmetics | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-PRES-006 | 4 | Preserve settings: accessibility, reduced motion, sound, music, haptics, Light/Dark | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-PRES-007 | 4 | Preserve private campaign-reset protections (rewardedStars, attemptCounter); do not reset the owner again | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-PRES-008 | 4 | No public campaign-reset button; no maintenance tools in the normal release | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-PRES-009 | 4 | Release keeps supporting v11 saves; any new schema has a tested forward migration from v11 and all prior formats | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-PRES-010 | 4 | Never silently initialise a new player because of a failed migration | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-PRES-011 | 4 | No unintended double rewards; anti-duplicate protections kept | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-PRES-012 | 4 | Do not change unrelated files or overwrite owner changes (build.gradle.kts label, design-references) | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-PRES-013 | 4 | No push, merge or Phase 19 | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-PRES-014 | 4 | Focused local commits per implementation group; no large videos/APKs/temp artifacts committed | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-AUDIT-001 | 5 | Review runtime footage/code for Home, Map, early gameplay, levels 1-20, 52, 72, multi-device, 8 identities, Hard/Super Hard, victories, Out of Moves, boosters, Journey, Spin, Crates, POWER CHARGE, Sector/World/Campaign Complete | P1 | COMPLETE | docs/PHASE18F_GAME_FEEL_AUDIT.md | — | 18E showcase contact sheets (46) + frames | — | Map/Spin/Crate/Journey judged from 18E sheets, not re-recorded | — |
| 18F-AUDIT-002 | 5 | Inspect input latency, rotation timing, connection feedback, flow, device visibility/animation, readability, dead time, victory transitions, sound repetition, reward timing, hierarchy, composition, anticipation, goals, personality, first session | P1 | COMPLETE | docs/PHASE18F_GAME_FEEL_AUDIT.md | — | — | — | — | — |
| 18F-AUDIT-003 | 5 | Write concise actionable docs/PHASE18F_GAME_FEEL_AUDIT.md | P1 | COMPLETE | docs/PHASE18F_GAME_FEEL_AUDIT.md | — | — | — | — | — |
| 18F-COIN-001 | 6 | Determine the exact root cause of the level 52 victory coin counter rollback (1540/1580/1540/1580) | P0 | COMPLETE | sig_gameplay_screen.dart (old HUD: balance − in-flight only once victory set) | test/game/economy/balance_presentation_test.dart (11); test/features/gameplay/coin_counter_presentation_test.dart (5, fails on old code: 'counter fell from 240 to 200') | before: build/evidence/phase18f/before/coin_l52_rollback_strip.png | 18E frames 08:10/08:11.57/08:12.40/08:15 inspected | — | — |
| 18F-COIN-002 | 6 | Reward committed safely exactly once, independent of animation timing | P0 | TESTED | lib/game/economy/balance_presentation.dart; lib/features/gameplay/sig_gameplay_{flow,settle,screen}.dart | test/game/economy/balance_presentation_test.dart (11); test/features/gameplay/coin_counter_presentation_test.dart (5, fails on old code: 'counter fell from 240 to 200') | — | — | — | — |
| 18F-COIN-003 | 6 | Visible balance stays at the pre-win value until the reward presentation begins | P0 | TESTED | lib/game/economy/balance_presentation.dart; lib/features/gameplay/sig_gameplay_{flow,settle,screen}.dart | test/game/economy/balance_presentation_test.dart (11); test/features/gameplay/coin_counter_presentation_test.dart (5, fails on old code: 'counter fell from 240 to 200') | — | — | — | — |
| 18F-COIN-004 | 6 | Flying coins travel to the balance; counter counts up naturally to the final value | P0 | TESTED | lib/game/economy/balance_presentation.dart; lib/features/gameplay/sig_gameplay_{flow,settle,screen}.dart | test/game/economy/balance_presentation_test.dart (11); test/features/gameplay/coin_counter_presentation_test.dart (5, fails on old code: 'counter fell from 240 to 200') | — | — | — | — |
| 18F-COIN-005 | 6 | Displayed balance never visually decreases during the reward sequence | P0 | TESTED | lib/game/economy/balance_presentation.dart; lib/features/gameplay/sig_gameplay_{flow,settle,screen}.dart | test/game/economy/balance_presentation_test.dart (11); test/features/gameplay/coin_counter_presentation_test.dart (5, fails on old code: 'counter fell from 240 to 200') | — | — | — | — |
| 18F-COIN-006 | 6 | Handle normal, Hard, Super Hard victories, zero-reward replay and partial star improvement | P0 | TESTED | lib/game/economy/balance_presentation.dart; lib/features/gameplay/sig_gameplay_{flow,settle,screen}.dart | test/game/economy/balance_presentation_test.dart (11); test/features/gameplay/coin_counter_presentation_test.dart (5, fails on old code: 'counter fell from 240 to 200'): first win, skip, zero-coin replay, reduced motion, double NEXT; unit: release on new attempt/failed save, second presentation, background unaffected (controller-driven) | — | — | Hard/Super Hard share the same HUD path; covered by the same code, not separate widget tests | — |
| 18F-COIN-007 | 6 | Handle fast NEXT taps, skipped animation, background/resume, app termination, interrupted animation | P0 | TESTED | lib/game/economy/balance_presentation.dart; lib/features/gameplay/sig_gameplay_{flow,settle,screen}.dart | test/game/economy/balance_presentation_test.dart (11); test/features/gameplay/coin_counter_presentation_test.dart (5, fails on old code: 'counter fell from 240 to 200'): first win, skip, zero-coin replay, reduced motion, double NEXT; unit: release on new attempt/failed save, second presentation, background unaffected (controller-driven) | — | — | Hard/Super Hard share the same HUD path; covered by the same code, not separate widget tests | — |
| 18F-COIN-008 | 6 | Handle reduced motion, screen disposal and multiple pending reward presentations | P0 | TESTED | lib/game/economy/balance_presentation.dart; lib/features/gameplay/sig_gameplay_{flow,settle,screen}.dart | test/game/economy/balance_presentation_test.dart (11); test/features/gameplay/coin_counter_presentation_test.dart (5, fails on old code: 'counter fell from 240 to 200'): first win, skip, zero-coin replay, reduced motion, double NEXT; unit: release on new attempt/failed save, second presentation, background unaffected (controller-driven) | — | — | Hard/Super Hard share the same HUD path; covered by the same code, not separate widget tests | — |
| 18F-COIN-009 | 6 | Automated regression tests for the coin presentation model | P0 | COMPLETE | lib/game/economy/balance_presentation.dart; lib/features/gameplay/sig_gameplay_{flow,settle,screen}.dart | test/game/economy/balance_presentation_test.dart (11); test/features/gameplay/coin_counter_presentation_test.dart (5, fails on old code: 'counter fell from 240 to 200') | — | — | — | — |
| 18F-COIN-010 | 6 | Before/after runtime evidence of the coin counter | P1 | IMPLEMENTED | — | — | — | — | after-recording pending (Group I) | — |
| 18F-COIN-011 | 6 | Audit other reward screens for equivalent balance rollback problems and fix them | P1 | COMPLETE | audited: sig_journey_screen (SigRollingCoins, rises after delay), sig_spin_generator (_shownCoins after flight), sig_power_charge_screen (_coins held while busy), store (purchases decrease legitimately), home (saved balance) | — | — | — | no other rollback found | — |
| 18F-ELEC-001 | 7 | Preserve the 8 saturated energy identities, their accessibility shapes and distinctions | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-ELEC-002 | 7.1 | Rotation: immediate pressed feedback and very small depth compression | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-ELEC-003 | 7.1 | Rotation: responsive 90-degree turn with controlled magnetic snap, tiny settle, stable final alignment, ~120-180 ms, no elastic wobble | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-ELEC-004 | 7.1 | Quick consecutive inputs: no missed moves, no duplicate charges, no corrupted board; every accepted move processed exactly once | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-ELEC-005 | 7.2 | Identify newly powered portions and propagate a travelling energy front from the source through actual connected paths | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-ELEC-006 | 7.2 | Respect straights, corners, junctions, crossings and loops; branches lit per the real network; light carried around corners | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-ELEC-007 | 7.2 | Restrained electrical detail at important junctions | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-ELEC-008 | 7.2 | Device activation follows the arriving energy | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-ELEC-009 | 7.2 | No uniform whole-board flash; no incorrect electrical paths; disconnected tiles stay visually clear | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-ELEC-010 | 7.2 | No repeated pulse duplication on cycles; rapid rotations invalidate outdated visual events | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-ELEC-011 | 7.2 | Authoritative state stays responsive; animations never block ordinary input | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-ELEC-012 | 7.3 | Tier 1 small connection: precise snap, small directional pulse, subtle highlight, short sound | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-ELEC-013 | 7.3 | Tier 2 longer connection: visible travelling energy, richer sound, junction glow, device reaction | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-ELEC-014 | 7.3 | Tier 3 multiple devices: coordinated wave, ascending notes, individual reactions, localized burst, stronger optional haptic | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-ELEC-015 | 7.3 | Tier 4 final completion: board-wide surge along the actual circuit, short readable solved moment, transition to victory | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-ELEC-016 | 7.3 | No distracting text for small actions; tiers tuned by runtime observation | P2 | NOT STARTED | — | — | — | — | — | — |
| 18F-ELEC-017 | 7.4 | Disconnection: power fades from the disconnected portion with a small discharge and device power-down; brief; no harsh sounds or screen shake | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-ELEC-018 | 7.5 | Identity-specific motion for all 8 identities (arcs, sparks, flow, double pulse, waves, shimmer, motes, sweeps) readable on small/dense boards in both themes | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-DEV-001 | 8 | Audit device size for every board size and placement | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-DEV-002 | 8 | Increase visible device size ~25-35% where space allows, responsive to space, density and edge | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-DEV-003 | 8 | No device overlap, clipping or interference with tile taps; devices supported on all four sides; board not reduced excessively | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-DEV-004 | 8 | Individual power-up and power-down personality for every existing device type (robot, lamp, fan, battery, motor and all others) | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-DEV-005 | 8 | Layered/articulated animation rather than whole-raster squash; no generic bounce for every device | P2 | NOT STARTED | — | — | — | — | — | — |
| 18F-DEV-006 | 8 | Powered idle animations inexpensive and subtle; reduced motion respected | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-SIG-001 | 9 | Recognise CLEAN CIRCUIT (no boosters) | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-SIG-002 | 9 | Recognise CLUTCH! (won on the final available move) | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-SIG-003 | 9 | Recognise POWER SURGE! (>=3 previously unpowered devices activated in one accepted move) | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-SIG-004 | 9 | PERFECT CIRCUIT! only when the verified minimum legal move count is matched; otherwise an accurate efficiency achievement | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-SIG-005 | 9 | BRILLIANT! for qualifying difficult puzzles solved with exceptional efficiency | P2 | NOT STARTED | — | — | — | — | — | — |
| 18F-SIG-006 | 9 | ON FIRE! at 3 consecutive qualifying wins; OVERCHARGED! at 5 | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-SIG-007 | 9 | Priority system: one primary achievement, secondary as small details; never all at once | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-SIG-008 | 9 | Short text, elegant animation, never obstructs the board during decisions, no praise for trivial actions | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-SIG-009 | 9 | Localisation-ready strings architecture | P2 | NOT STARTED | — | — | — | — | — | — |
| 18F-VIC-001 | 10 | Preserve the approved victory identity, ribbons, stars, colours and reward language | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-VIC-002 | 10.1 | Sequence: final rotation lands, energy completes path, final devices react, solved moment, victory enters, stars land with impacts | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-VIC-003 | 10.1 | Sequence: achievement appears when earned, rewards fly to actual destinations, streak/world progress updates, NEXT usable promptly | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-VIC-004 | 10.1 | Presentation skippable/acceleratable safely with correct monetary rewards | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-VIC-005 | 10.2 | Normal victory clean, quick and satisfying | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-VIC-006 | 10.2 | Hard victory: stronger electrical framing and richer musical response | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-VIC-007 | 10.2 | Super Hard victory: distinctive controlled lightning | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-VIC-008 | 10.2 | Perfect victory: gold-and-electric accent with signature sound | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-VIC-009 | 10.2 | Clutch victory: brief relief then strong reward moment | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-VIC-010 | 10.2 | Overcharge victory: energised board composition and expressive Ohmi | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-VIC-011 | 10.2 | Milestone victory connects visually to the world being powered | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-VIC-012 | 10.2 | Avoid stacking all effects at once | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-VIC-013 | 10.3 | Ohmi visible in victory, reacts to the result, not awkwardly cropped, outside the interaction path | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-VIC-014 | 10.4 | Zero-coin replay: no fake coin reward, no +0 celebration; emphasise completion, stars, efficiency, discreet personal best; never feels like an error | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-STREAK-001 | 11 | OVERCHARGE win streak with compact five-stage electrical indicator | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-STREAK-002 | 11 | Integrated into Home and Victory; minimal gameplay indicator only if HUD not compromised; no large new panel | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-STREAK-003 | 11.1 | Stages Charging / Building Power / Energized / High Voltage / Overcharged, each visually distinct | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-STREAK-004 | 11.1 | At five: polished electrical celebration, distinctive Ohmi reaction, energised frame, signature audio, clear benefit communication | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-STREAK-005 | 11.2 | Prototype rewards: 3 wins = 1 Free Turn, 5 wins = 1 Hint | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-STREAK-006 | 11.2 | Economy evaluation: realistic sessions, booster prices, Journey/daily comparison, novice/average/expert, farming, daily caps, replay farming, historical protections | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-STREAK-007 | 11.2 | If damaging, keep visuals and put grants behind a disabled configurable flag; no unrelated economy changes | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-STREAK-008 | 11.3 | Explicit tested rules: first-time wins, historical replays, private-reset replays, failed attempts, boosters, +5 moves, undo | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-STREAK-009 | 11.3 | Explicit tested rules: app close, background/resume, restarting unfinished level, interrupted rewards, daily boundaries, reaching 5, beyond 5 | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-STREAK-010 | 11.3 | Completed loss resets the streak; continuation before final loss consistent; background never penalises | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-STREAK-011 | 11.3 | No paid streak protection, no forced ads, no manipulative countdowns; rewards never issued twice | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-WORLD-001 | 12 | Campaign progression visibly restores power to the world using existing worlds/islands/sectors; no new currency, timers or city-building | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-WORLD-002 | 12.1 | World evolution via registered overlays tied to visible objects (windows, structures, roads, paths, machinery, signs); no global brightness or random particles | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-WORLD-003 | 12.2 | First sector milestones at levels 1, 3, 5, 10, 15, 20, 30, 50, 75, 100 adapted to the actual artwork; early changes | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-WORLD-004 | 12.3 | Milestone victories show a small integrated world progression preview with accurate copy (e.g. DISTRICT ONLINE!, N LEVELS TO THE NEXT UPGRADE) | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-WORLD-005 | 12.3 | Not every level interrupted; never forced through Home after ordinary victories | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-WORLD-006 | 12.4 | Home communicates restored, currently powering, next milestone, and closeness; architecture recognisable; less clutter | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-WORLD-007 | 12.5 | Reusable world progression architecture | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-WORLD-008 | 12.5 | Authored progression across all 20 worlds, world 1 most polished, no identical coordinates across incompatible art | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-WORLD-009 | 12.5 | Document truthful art gaps; no false claims about upscaled or generic overlays | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-WORLD-010 | 12.5 | Progression recovers after reopening; derived from campaign data where possible | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-OHMI-001 | 13 | Coherent emotional state system preserving the approved character design | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-OHMI-002 | 13 | Idle: hover/breathing, blink, head movement, antenna | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-OHMI-003 | 13 | Thinking: looks toward board after inactivity; never reveals the answer | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-OHMI-004 | 13 | Good connection and multiple devices reactions | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-OHMI-005 | 13 | Low moves concern and last-move-win surprise/relief | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-OHMI-006 | 13 | Loss disappointment with encouraging retry reaction | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-OHMI-007 | 13 | Win streak rising energy and distinct Overcharge reaction; world progression reaction | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-OHMI-008 | 13 | No constant interruptions, never covers board elements, few text bubbles, cooldowns | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-OHMI-009 | 13 | Reference-conditioned pose generation if available; else layered animation from approved art; document missing poses; never misrepresent | P2 | NOT STARTED | — | — | — | — | — | — |
| 18F-AUDIO-001 | 14 | Audit existing in-game audio | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-AUDIO-002 | 14.1 | Improved tile press, rotation, snap, connection, long connection, junction, device activation, multi-device, discharge | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-AUDIO-003 | 14.1 | Improved low moves, final move, booster, star impact, coin collection, victory, Perfect, Clutch | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-AUDIO-004 | 14.1 | Streak progression, Overcharge, building activation, sector/world restoration, campaign completion sounds | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-AUDIO-005 | 14.1 | Multiple subtle variations for frequent sounds; no random pitch; identities distinguishable; musical intervals | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-AUDIO-006 | 14.2 | Original music: Home (welcoming), Gameplay (calm loop), Difficult (tension layer), Low moves (restrained rhythm), Victory (resolution), World complete (richer) | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-AUDIO-007 | 14.2 | Music not restarted every level; no abrupt cuts or loop seams; smooth transitions and ducking | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-AUDIO-008 | 14.3 | Respect music/SFX settings; no clipping; voice limits; preloading; background/resume; no duplicate music; no overlapping uncontrolled victory sounds | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-AUDIO-009 | 14.3 | Only original/compatibly licensed audio; no purchases | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-AUDIO-010 | 14.3 | Original game audio recordings plus separately labelled normalized listening copies | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-FIRST-001 | 15 | Audit first 20 levels as a new player; assess Blue/Orange repetition | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-FIRST-002 | 15 | Level 1 satisfying first connection within seconds; levels 2-3 device reaction and first world improvement | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-FIRST-003 | 15 | Levels 4-5 interesting connection and early short-term goal; 6-10 memorable multi-device sequence where supported | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-FIRST-004 | 15 | Levels 11-15 more variety, milestone anticipation, booster discovery; 16-20 anticipation of next identity and world | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-FIRST-005 | 15 | Level 21 Plasma Green as a genuine discovery; tasteful preview before unlock | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-FIRST-006 | 15 | Preserve authoritative level designs; proposed changes only as isolated QA prototypes, documented | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-FIRST-007 | 15 | No forced tutorials after understanding, no popup overload | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-HUD-001 | 16 | Audit gameplay screen in both themes and all board sizes | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-HUD-002 | 16 | Maintain large square tiles, ~10% radius, saturated colours, clear paths, contrast, legible moves, clear goals, accessible boosters, board ~90% width | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-HUD-003 | 16 | Reduce empty space above/below board; improve device visibility and active/inactive separation | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-HUD-004 | 16 | Improve dense readability, HUD hierarchy, balance, low-move feedback, booster readability, touch targets, device alignment, safe areas | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-HUD-005 | 16 | No extra buttons, pills, pastels or gradients; keep blue/navy/gold/electric language | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-FAIL-001 | 17 | Out of Moves in both themes: what happened, lives, retry cost, correct +5 moves price, unavailable boosters understandable | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-FAIL-002 | 17 | Ohmi expressive on failure; retry responsive; next attempt starts smoothly | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-FAIL-003 | 17 | Life consumption animation: heart contracts, small crack/energy release, remaining hearts settle, retry begins | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-FAIL-004 | 17 | No duplicate lives, no double charge, +5 prices verified against the authoritative economy, no mandatory ads | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-REWARD-001 | 18 | Consistent Journey, Power Spin, Crates, Discovery Lab, Store, insufficient coins, POWER CHARGE, Sector/World/Campaign Complete | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-REWARD-002 | 18 | Consistent conventions: item art, quantity, coin counter, booster inventory, collect, flight, safe areas, themes, Ohmi, skippable | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-REWARD-003 | 18 | Preserve reward calculations/eligibility; keep POWER CHARGE three-stage offer and safeguards | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-REWARD-004 | 18 | No real ad network, no credentials, simulated ads QA-only, no new ad placements | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-PERF-001 | 19 | Engineer new effects for 60 FPS; never present old OPPO numbers as 18F results | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-PERF-002 | 19 | Preserve static board rendering, tile caching, SigStill, cached backdrop, HUD repaint control, audio preloading | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-PERF-003 | 19 | Animate only changed regions, cache layers, avoid saveLayer/blur, bounded reusable particles, dispose images/controllers, no frame allocations, stop invisible animations | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-PERF-004 | 19 | Automatic visual quality adaptation reducing decoration before essential feedback | P2 | NOT STARTED | — | — | — | — | — | — |
| 18F-PERF-005 | 19 | No blanket 30 FPS cap; no silent removal of approved quality | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-PERF-006 | 19 | Emulator profiling/host measurements/performance smoke tests, clearly separated from physical measurements | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-A11Y-001 | 20 | Test Light and Dark at 320x568, 360x740, 390x844, 412x915 and more | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-A11Y-002 | 20 | Text scale 1.0 and 1.3, gesture navigation, safe-area insets, dense and small boards | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-A11Y-003 | 20 | Reduced motion, music off, sound off, haptics off | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-A11Y-004 | 20 | Colour-blind support; power never conveyed by colour alone; no rapid full-screen flashing or aggressive shake | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-TEST-001 | 21 | Run all existing tests; never weaken tests | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-TEST-002 | 21 | Tests: rapid rotation, consecutive input, propagation, branches/loops, disconnection, multi-device, device states | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-TEST-003 | 21 | Tests: victory sequence, coin presentation, interrupted rewards, zero-coin replay, reset-save compatibility, fresh saves | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-TEST-004 | 21 | Tests: streak progression, interruption, daily caps, duplicate prevention, persistence | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-TEST-005 | 21 | Tests: world progression and persistence, first-time celebrations, historical Journey claims | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-TEST-006 | 21 | Tests: boosters, lives/retry, +5 moves, save migration, background/resume, reduced motion, themes, layouts, audio/haptic prefs, controller disposal | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-TEST-007 | 21 | dart format, flutter analyze, flutter test, campaign reproducibility, release build exclusions | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-TEST-008 | 21 | Relevant integration tests on the emulator | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-CMP-001 | 22 | Profile A fresh player and Profile B private-reset player in isolated environments | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-CMP-002 | 22 | Compare experiences, improve replay presentation without duplicate rewards, document differences | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-REC-001 | 23 | Evidence folder structure build/evidence/phase18f/ with all listed subfolders | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-REC-002 | 23.1 | Genuine continuous 10-15 min fresh-player session from level 1, legal input, real time, no save edits/debug skips | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-REC-003 | 23.1 | Separately labelled QA recordings for features the session does not naturally reach | P2 | NOT STARTED | — | — | — | — | — | — |
| 18F-REC-004 | 23.2 | 3-5 min focused showcase covering all listed improvements with emulator/QA labels | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-REC-005 | 23.3 | Before/after comparisons: gameplay, electricity, devices, victory, Home, Living World, sound | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-REC-006 | 23.4 | Capture quality: native portrait, 1080p where feasible, real 60 or 30 FPS, clean audio, no debug banner, no interpolation | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-REC-007 | 23.4 | Inspect exports for corruption, freezes, gaps, desync, cropping, missing assets, captions, jumps | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-REC-008 | 23.4 | MANIFEST.md with timestamps, contact sheets from recordings, original audio plus labelled normalized copy | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-APK-001 | 24 | Release APK: same id, label, icon, signing; compatible versionCode; v11 compatible | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-APK-002 | 24 | Release APK: no reset UI, maintenance tools, debug banner, dev shortcuts, fake ads, test inventory or automatic reset; verified in the compiled artifact | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-APK-003 | 24 | QA APK with isolated id, installs alongside, clearly marked; QA access for levels, identities, streak states, world states, devices, victory variants, simulated POWER CHARGE, theme previews, fresh player | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-APK-004 | 24 | Both APKs in build/evidence/phase18f/final/ with commit in filenames; signing verified against b03d404 | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-APK-005 | 24 | Emulator in-place upgrade over a v11 private-reset save with continued progress: level, coins, boosters, lives, protections, Journey, settings, events survive; no maintenance UI | P0 | NOT STARTED | — | — | — | — | — | — |
| 18F-APK-006 | 24 | PowerShell 5.1 commands for the owner using serial 97dc1f89 (printed only, not executed) | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-DOC-001 | 25 | PHASE18F_REPORT, GAME_FEEL_AUDIT, PROGRESS, ELECTRICITY, LIVING_WORLD, OVERCHARGE_ECONOMY, AUDIO, PERFORMANCE, QA, DEVICE_CHECKLIST | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-DOC-002 | 25 | Review archive SnapCircuit_18F_Review.zip with report, audit, screenshots, contact sheets, comparisons, manifests, economy summary, limitations | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-REVIEW-001 | 26 | Final player self-review answering the 16 questions; refine anything cheap or unfinished | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-REVIEW-002 | protocol 5 | Three self-review passes: technical, art/game feel, player experience | P1 | NOT STARTED | — | — | — | — | — | — |
| 18F-REVIEW-003 | protocol 6 | Independent specialist subagent reviews where resources permit | P2 | NOT STARTED | — | — | — | — | — | — |
| 18F-REVIEW-004 | protocol 9 | Final reconciliation and docs/PHASE18F_FINAL_COMPLIANCE.md with exact counts | P0 | NOT STARTED | — | — | — | — | — | — |
