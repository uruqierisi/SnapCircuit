# Phase 18C — Premium visual experience: report

_2026-12-19 · branch `feature/phase-18-premium-quality` · baseline
`d559b98` · not pushed, not merged, Phase 19 not started._

## 1. Commits

| Commit | Change |
|---|---|
| `efa5784` | Power Spin Generator in Ohmi's lab chamber |
| `13be6c0` | Energy Crates open on the lab's charging bay |
| `6c7005c` | Ohmi's Power Workshop store and purchase delivery |
| `e823b0d` | New devices are discovered in Ohmi's lab |
| `5ab56fd` | Journey Claim All presents from the Journey pylon |
| `d7983fa` | Ohmi thinks on Out of Moves; NEW badge clears the icon |
| (docs) | This report, audit, manifest, performance, remaining work |

Unchanged: puzzle rules, levels, economy, prices, odds, crate contents,
progression, saves, test-store behaviour. Not committed (not mine):
`android/app/build.gradle.kts` app label change and the untracked
`design-references/` folders.

## 2. Status by item

| § | Item | Status |
|---|---|---|
| 0 | Visual audit | IMPLEMENTED AND VERIFIED (`PHASE18C_VISUAL_AUDIT.md`) |
| 2 | Scene art (spin chamber, crate bay, discovery lab, workshop) | IMPLEMENTED AND VERIFIED (host + emulator) |
| 2 | Store art (coin canister/chest, Surge Bundle, delivery machine), Journey pylon | IMPLEMENTED AND VERIFIED |
| 2 | Coin reactor, booster toolkit, medals, badges | PARTIALLY IMPLEMENTED (generated, not used) |
| 2 | Ohmi 12-pose art | BLOCKED (text-only generation drifted twice; prompts ready) |
| 2 | World islands ≥ 768 px | BLOCKED (needs reference-image generation; no upscaling) |
| 3 | Power Spin full screen, odds panel, Ohmi, timeline, ticks | IMPLEMENTED AND VERIFIED |
| 3.4 | Balance held until the reveal, then counted up | IMPLEMENTED AND VERIFIED (test 1500→1540; emulator frame shows 1500 with +40 revealed) |
| 3.5 | Lives fallback "+40 COINS / Your lives are already full!" | IMPLEMENTED AND VERIFIED (test) |
| 4 | Crate cinematic on the charging bay, Ohmi, tier styles, grant once | IMPLEMENTED AND VERIFIED (Charge on emulator; Spark/Surge host only) |
| 5 | Workshop header, product cards, coin art by size, Surge banner with TEST STORE | IMPLEMENTED AND VERIFIED |
| 5 | Lives / Looks improvements | PARTIALLY IMPLEMENTED (refill art enlarged; Looks banner unchanged) |
| 6 | Confirmation stage, receipt, missing amount, PLAY TO EARN | IMPLEMENTED AND VERIFIED |
| 6 | Delivery sequence (2.1 s), counters, once only | IMPLEMENTED AND VERIFIED (tests + emulator) |
| 7 | Journey Claim All: pylon, Ohmi, exact totals | IMPLEMENTED AND VERIFIED (owner case 26 / 1500→1860 / 1 Hammer, 2 Hint, 1 Undo, 1 Free Turn as a unit test and on the emulator) |
| 8 | Device Discovery Lab with device-specific activation | IMPLEMENTED AND VERIFIED (lamp on emulator; fan/robot/cell host) |
| 9 | Ohmi personality system | PARTIALLY IMPLEMENTED (`SigOhmiActor` acts in spin, crates, workshop, lab, journey; new faces; no new pose art) |
| 10 | Victory / Out of Moves refinement | PARTIALLY IMPLEMENTED (Out of Moves face only; victory unchanged) |
| 11 | Home NEW badge overlap | IMPLEMENTED AND VERIFIED (test at 320/360/412) |
| 11 | Power Events cards/headers | NOT IMPLEMENTED |
| 12 | Destination transfers | PARTIALLY IMPLEMENTED (spin coins fly to the scene meter; journey coins to the HUD as before) |
| 13 | Audio additions, recording | NOT IMPLEMENTED |
| 14 | Performance profiling | IMPLEMENTED BUT NOT VERIFIED ON HARDWARE (emulator, `PHASE18C_PERFORMANCE.md`) |
| 16 | Tests | IMPLEMENTED AND VERIFIED: 1,449 tests pass |
| 17 | Two review passes per priority scene | IMPLEMENTED AND VERIFIED (audit §2) |
| 18 | Recordings | PARTIALLY IMPLEMENTED (8 of 32 + showcase) |
| 19 | Docs, APK, commits | IMPLEMENTED AND VERIFIED |

## 3. Checks

`dart format` clean · `flutter analyze` no issues · `flutter test` 1,449
passed. Emulator: 13 scene runs, zero error lines.

## 4. Evidence

| Path | Content |
|---|---|
| `build/evidence/phase18c/snap_circuit_phase18c_d7983fa_release.apk` | Installable release APK (includes the uncommitted local app-label change in `build.gradle.kts`) |
| `build/evidence/phase18c/video/01–08_*.mp4` | Emulator recordings, dark theme |
| `build/evidence/phase18c/phase18c_showcase.mp4` | Clips 01–06 joined (6 min) |
| `build/evidence/phase18c/screenshots/` | Host renders and emulator frames |
| `build/evidence/phase18c/before_after/` | 18B vs 18C pairs |
| `build/evidence/phase18c/performance/` | Frame and memory output |
| `build/evidence/phase18c/assets/` | Asset contact sheet |
| `build/evidence/phase18c/audio/` | Empty: no audio work this phase |

## 5. Not done in this phase

See `PHASE18C_REMAINING_WORK.md`. **Phase 18C is not complete:** Ohmi pose
art, 768 px worlds, audio, Power Events, victory refinement, most
recordings and all physical-device verification remain.
