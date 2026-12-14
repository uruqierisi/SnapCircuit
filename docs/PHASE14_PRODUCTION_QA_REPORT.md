# Phase 14 Report: Production QA and Optimization

_2026-12-14, `feature/post-5.5-commercial-development`, after Phase 16
(10,000 levels). Device: Android emulator `sdk_gphone64_x86_64`, Android
17 (API 37), GPU through the emulator's OpenGL ES translator on Intel UHD
Graphics. The OPPO A72 was not connected, so its hardware queue is still
pending (see `AUTONOMOUS_DEVELOPMENT_PROGRESS.md`)._

## 1. Gates

| Gate | Result |
|---|---|
| `dart format --set-exit-if-changed .` | Clean |
| `flutter analyze` | No issues |
| `flutter test --coverage` | **956 passed**, 0 failed; 96.0 % line coverage |
| Campaign validator `--all` | 10,000 / 10,000 PASS, 0 duplicates (Phase 16) |
| Device suites (isolated `.test` app, D-057) | **12 / 12 pass** (§3) |

Coverage per area is in `build/evidence/phase14/coverage.txt`. Pure
modules are 82.7–100 %. One file is below 80 %: `lib/app/app.dart`, at
78.9 % (15 of 19 lines; the release-only composition branches). Gaps
closed in this phase: `lib/features/analytics` went from 73.7 % to 100 %
with a session-length test.

## 2. Defects found and fixed

| # | Defect | Severity | Fix | Regression test |
|---|---|---|---|---|
| 1 | Sector celebration card drew one progress segment per 10-level sector of the whole campaign (1,000 with 10,000 levels); the row overflowed by 3,654 px on the device | High (Phase 16 regression, visible to every player reaching sector 2) | Legacy sector milestones count the original 10 sectors | `milestones_10000_test.dart` |
| 2 | Victory action said NEXT LEVEL on the campaign's final level (it went home) | Low | Reads DONE | `signature_screen_test.dart` |
| 3 | Rank ladder topped out at 300 stars (≈ level 100), so it stayed frozen for 9,900 levels | Medium (long-term progression) | Five more cosmetic ranks to 24,000 stars (D-071) | `player_store_test.dart`, `sig_profile_ranks_test.dart` |

Test-harness fixes, not product changes:
- Seven device suites seeded progress without marking earlier milestones
  as seen. They predate Phase 11.5, so a celebration covered Home.
  `ProdProfile.seedSeen` now models a returning player, and the
  celebrations suite keeps `seed`.
- The journey and showcase suites assumed fixed timings that the D-067
  internet check and slow debug frames break. They now wait for the
  attribution and for the session.

No test was disabled or removed.

## 3. Device verification (emulator)

| Suite | Covers | Result |
|---|---|---|
| `phase5_5_journey_test` | 18-step journey, persistence, restart | ✅ |
| `phase5_5_screens_test` | Every screen, light and dark | ✅ |
| `phase5_5_showcase_test` | Map, replay, wins, transitions | ✅ |
| `save_persistence_test` | Kill and restart mid-attempt | ✅ |
| `hardware_boosters_test` (profile) | All five boosters | ✅ |
| `phase5_5_perf_test` (profile) | Frame timings (§4) | ✅ |
| `phase9_daily_test` | Daily reward, challenge, streak | ✅ |
| `phase10_events_test` | Reactor, crates | ✅ |
| `phase11_ads_test` | Watch & Earn with the dev fake (no live ads, D-068) | ✅ |
| `phase11_5_celebrations_test` | Device and sector celebrations | ✅ (after fix #1) |
| `connectivity_test` | Real network loss and restore | ✅ |
| `phase16_campaign_test` | 100 → 101, wins at 2101, 5001, 7501, 10000 | ✅ |

Logs: `build/evidence/phase14/` and `build/evidence/phase16/`.

## 4. Performance (profile mode, emulator)

Frame times in ms (`phase5_5_perf_test`, profile build):

| Scenario | Build p50 / p95 / p99 | Raster p50 / p95 / p99 | Total p50 / p95 / p99 | Frames over 16.7 ms |
|---|---|---|---|---|
| Home idle | 1.4 / 4.6 / 8.6 | 16.2 / 25.3 / 28.6 | 26.7 / 49.1 / 58.7 | 39 % |
| Small board (L1) idle | 2.3 / 5.2 / 10.8 | 15.2 / 18.2 / 21.9 | 21.6 / 27.0 / 33.6 | 19 % |
| 7×7 board (L100) idle | 2.6 / 5.9 / 10.7 | 15.0 / 17.9 / 20.5 | 21.6 / 26.1 / 30.7 | 16 % |
| Multichannel (L41) | 2.5 / 6.4 / 10.5 | 5.8 / 18.1 / 24.6 | 12.7 / 27.7 / 37.8 | 10 % |
| Rapid taps 7×7 | 3.5 / 10.8 / 21.8 | 15.2 / 25.8 / 34.8 | 23.2 / 50.7 / 67.2 | 28 % |
| Rapid taps 7×7, audio off | 3.5 / 7.8 / 10.9 | 15.1 / 18.5 / 23.1 | 23.6 / 30.4 / 34.9 | 21 % |
| Victory | 4.3 / 8.5 / 11.9 | 14.7 / 19.3 / 22.2 | 24.4 / 31.2 / 41.5 | 20 % |
| Level transition | 2.9 / 6.6 / 11.1 | 14.9 / 19.8 / 21.5 | 22.8 / 33.1 / 41.9 | 18 % |
| Repeated retry | 2.8 / 8.8 / 13.8 | 14.5 / 20.5 / 27.1 | 21.8 / 37.7 / 52.7 | 20 % |
| Map scroll (sector view) | 2.8 / 6.7 / 9.6 | 14.7 / 18.0 / 23.6 | 21.3 / 28.7 / 36.6 | 16 % |

Boosters in profile mode (action to settled): Hint 113 ms, Undo 424 ms,
Free Turn 858 ms, Shuffle 932 ms, Hammer 1,062 ms. The longer ones include
their animations. Raster p95 is 16–22 ms.

**Interpretation.**
- Build (UI-thread) cost is low everywhere: p95 at most 10.8 ms.
- Raster time of about 15 ms at p50 dominates in every scenario,
  including idle. That points to the emulator's translated GL path, not
  the app. **This is not evidence of 60 FPS, and none is claimed.** On
  this emulator the app renders at roughly 40–47 fps median.
- Rapid taps with audio on show a heavier tail (p99 67 ms) than with
  audio off (35 ms). Audio playback costs show up under tap bursts on the
  emulator. Confirm on hardware before optimizing.
- Real-device frame timing stays queued for the OPPO A72.

**Memory.** The campaign keeps at most 500 levels resident (segment 1
plus 4). Emulator logs show 2 segments resident while playing any level.
Device PSS was not compared with the 100-level build, because only debug
builds can run beside the owner's app on a personal phone.

## 5. Persistence and rules (automated)

Covered by unit and widget tests, re-run in this phase:
- Save migrations v1–v8.
- Atomic write with `.bak` and corruption recovery.
- Duplicate-reward resistance: transaction ids, new stars only, one daily
  claim.
- A clock moved back grants no lives and no second daily claim.
- Event expiry.
- Attempts past level 100 survive a restart.

The internet requirement (D-067) is verified on the device.

## 6. UI and accessibility

- Viewport regression over 6 sizes: small, tall and large.
- WCAG AA contrast for both palettes (tests).
- Reduced motion paths.
- Semantics labels on map nodes, sector bar and world picker.
- Profile ranks fit at 360 dp in both themes.
- Screens captured in light and dark on the device: no clipping or
  covered controls found.

## 7. Open items

- OPPO A72 queue: booster timing, frame timing, recording.
- `lib/app/app.dart` at 78.9 % line coverage.
- Audio cost under rapid taps (§4) needs measurement on hardware.
