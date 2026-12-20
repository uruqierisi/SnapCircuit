# Autonomous Development Progress (Phases 6–15)

_Running log for the owner's Master Autonomous Development Prompt (D-056).
Another session can resume from here._

**Branch:** `feature/post-5.5-commercial-development`, from
`feature/phase-5.5-production-design` (`eeeb2bb`).

**Never:**
- push, merge into `main`, publish or spend money;
- touch the owner's install or save;
- commit with AI trailers.

**Device rule.** On the owner's OPPO A72 (`97dc1f89`), always use
`-P snapTestId=true --keep-app-running` (D-057, Phase 6 report §5).

| Phase | Status | Report | Notes |
|---|---|---|---|
| 6 Boosters and audio | **Done** (hardware timing pending) | `docs/PHASE6_BOOSTERS_AND_PERFORMANCE_REPORT.md` | 688 tests; `lib/services` 95.1 % |
| 7 Home Hub, navigation, map | **Done** (hardware review pending) | `docs/PHASE7_COMMERCIAL_GAME_HUB_REPORT.md` | 698 tests; Shop and Events tabs arrive with Phases 8 and 10 |
| 8 Economy, store, profile, collection | **Done** (hardware review pending) | `docs/PHASE8_ECONOMY_AND_COLLECTION_REPORT.md` | 722 tests; save v3; Store tab |
| 9 Dailies and streak | **Done** | `docs/PHASE9_RETENTION_SYSTEMS_REPORT.md` | 770 tests; save v4; verified on OPPO |
| 10 Events, Reactor, Crates | **Done** | `docs/PHASE10_POWER_EVENTS_REPORT.md` | 814 tests; save v5; emulator verified |
| 11 Ads / Watch & Earn | **Done** | `docs/PHASE11_ADVERTISING_REPORT.md` | 840 tests; save v6; no live SDK (owner actions) |
| 11.5 Milestone celebrations (owner request) | **Done** | `docs/PHASE11_5_CELEBRATIONS_REPORT.md` | 860 tests; save v7; emulator verified with recording |
| 11.6 Internet required (owner) | **Done** | D-067 | Real-network emulator test; ads deferred (D-068) |
| 12 IAP infrastructure | **Done** | `docs/PHASE12_PURCHASE_INFRASTRUCTURE_REPORT.md` | Save v8; no live store, no billing permission |
| 13 Analytics interface | **Done** | `docs/PHASE13_ANALYTICS_REPORT.md` | Local only, release records nothing |
| 16 10,000-level campaign (owner) | **Done** | `docs/PHASE16_CAMPAIGN_10000_REPORT.md` | 950 tests; 10,000 levels validated; emulator verified to level 10,000 |
| 14 Production QA | **Done** (OPPO timing pending) | `docs/PHASE14_PRODUCTION_QA_REPORT.md` | 956 tests; 12/12 device suites; 3 defects fixed |
| 15 Release readiness | **Done** (nothing published) | `docs/PHASE15_RELEASE_READINESS_REPORT.md` | Target API 36; signing via owner key; store drafts |

## Hardware queue (run when the OPPO is connected)

Keep the phone unlocked: ColorOS sleeps after 30 s, and a sleeping screen
stalls screenshot capture. During runs, send `input keyevent KEYCODE_WAKEUP`
every 15 s. Settings cannot be changed from adb.

1. **Done 2026-12-13.** Visual review of every screen in both themes
   (`phase5_5_screens_test`), in `build/evidence/owner_update/screens/`.
2. **Done.** Phase 9 dailies (`phase9_daily_test`), Dark captures. Re-run for
   the Light captures.
3. **Pending.** `hardware_boosters_test` in `--profile`: all five boosters,
   with timings.
4. **Pending.** `phase5_5_perf_test` in `--profile`. Compare rapid taps
   against `rapid_taps_…_no_audio` (OPPO baseline: raster p95 44.4 ms with
   sound, 21.1 ms without). Also take `dumpsys meminfo` for the test id.
5. **Pending.** `phase5_5_journey_test` and `phase5_5_screens_test` for the
   new cinematic intro (D-062).
9. **Pending.** `phase11_ads_test` on the OPPO (it passed on the emulator).
10. **Pending.** `phase11_5_celebrations_test` on the OPPO (it passed on the
   emulator).
8. **Pending.** `phase10_events_test` on the OPPO (it passed on the
   emulator).
11. **Pending.** `phase16_campaign_test` (100 → 101 and wins at 2101,
   5001, 7501, 10000) and the map world picker on the OPPO; it passed on
   the emulator.
6. **Pending.** Re-record cold starts after the system-bar fix:
   `python scripts/device/record_cold_start.py --device 97dc1f89 --scrcpy
   <scrcpy.exe> …` (see `docs/STARTUP_EXPERIENCE_REPORT.md` §4).
   Expected: 0 white navigation-bar frames. Then check that the production
   app's `lastUpdateTime` is still 2026-12-13 13:37:31.
7. **Done 2026-12-13.** Three OPPO cold-start recordings of the D-062
   intro (`build/evidence/startup/before_bar_fix/`). They found the white
   navigation bar, now fixed.

The phone was disconnected by the owner (laptop battery). Phases 10 and on
continue on the emulator (Pixel 10 API 37; launch it with `-memory 2048
-no-snapshot-load` on this low-memory host). The queue above runs when the
OPPO returns.

## Log

- **2026-12-13: Phase 6.**
  - **Boosters.** Domain, UI and save v2.
  - **Audio.** Preloaded voices with no focus and coalescing.
  - **Device safety.** Test app id.
  - **Emulator.** Too noisy to show the audio effect on frame times (report §3).
  - **Uninstall hazard.** `flutter drive` uninstalls the base id after a run;
    mitigated with `--keep-app-running`.
- **2026-12-13: Phase 7.**
  - **Hub shell.** Home, Levels and Devices.
  - **Home.** The power-field environment, with the live lives countdown.
  - **Map.** The level preview sheet, locked explanation and back-to-level
    chip.
  - **Evidence.** In `build/evidence/phase7/`; the Phase 5.5 captures are
    kept intact.
- **2026-12-13: Phase 8.**
  - **Audit.** Deterministic economy simulator; GDD prices unchanged.
  - **Store.** Coin-only packs and refill behind a confirm sheet.
  - **Profile.** Badge, rank and lifetime counters (save v3).
  - **Collection.** Locked detail, badge action, completion meter; fixed the
    device detail's missing `Material` (debug underlines since Phase 5.4).
  - **Evidence.** `build/evidence/phase8/screens` (38 captures).
- **2026-12-13: Owner update (D-060).**
  - **Lives.** 3 minutes per life.
  - **Buttons.** Shared outlined secondary button.
  - **Launch.** Studio intro.
  - **Home.** Power-lab Home.
  - **Icon.** Concept A.
  - **Device.** All screens verified on the OPPO in both themes. A launch
    cross-fade overlap was found and fixed.
  - **Report.** `docs/OWNER_UPDATE_PHASE8_REVIEW_REPORT.md`.
- **2026-12-13: Phase 9 (D-061).**
  - **Systems.** Daily rewards, Voltage Streak and the daily challenge (free,
    solver-verified, date-seeded, with a fallback pool).
  - **Save.** v4.
  - **Economy.** Re-audited with dailies.
  - **Device.** Run on the OPPO.
  - **Next.** Phase 10 (events, Power Reactor, Energy Crates, Events tab).
  - **Phone.** It disconnected after the Phase 9 run; device items 3–5 are
    queued.
- **2026-12-13: Startup redesign (D-062).**
  - **Owner review.** The studio intro was rejected.
  - **Replacement.** A 1.8 s cinematic intro on navy, with the official
    logo revealed.
  - **Recordings.** Three OPPO cold-start recordings: 1.06–1.17 s to the
    first window frame on warm runs, and Home at about 2.8 s.
  - **Device defect.** The white navigation bar during the native launch
    window was found on the device and fixed.
  - **Still queued.** Re-recording on the OPPO.
  - **Next.** Phase 10 on the emulator.
- **2026-12-13: Phase 10 (D-063).**
  - **Events.** A deterministic local calendar: the weekly Power Reactor and
    rotating 3-day challenges.
  - **Crates.** Energy Crates with fixed contents, opened once, with safe
    expiry.
  - **Save.** v5.
  - **Home.** An EVENTS button.
  - **Verification.** Emulator integration test in both themes.
  - **Next.** Phase 11 (ads abstraction, test ids and dev fake only).
- **2026-12-13: Phase 11 (D-064).**
  - **Built.** The ad architecture, Watch & Earn, recovery placements,
    interstitial pacing and save v6.
  - **No SDK yet.** Adding one needs a permission and owner approval.
  - **Verification.** Emulator test with the dev fake.
  - **Owner requests received.**
    - Milestone celebrations, inserted as Phase 11.5 before IAP.
    - A demo release APK, built from the Phase 11 commit to
      `build/demo/SNAP_CIRCUIT_Demo.apk`.
- **2026-12-13: Demo APK delivered.** `flutter build apk --release` at
  `9d1e727` (Phase 11), copied to `build/demo/SNAP_CIRCUIT_Demo.apk`
  (54,462,111 bytes, SHA-256 `5ba20bcb…e4e4cc`). Package
  `com.elevateurbox.snapcircuit`, 0.1.0 (1), signed with the existing
  release config (debug key; no `key.properties`). Not installed anywhere.
- **2026-12-13: Phase 11.5 (D-065).**
  - **Built.** Milestone rules, save v7 `celebrated`, device / sector /
    event / campaign celebration overlay and queue, victory and Home
    triggers.
  - **Verification.** 860 tests; emulator test in both themes; screen
    recording of the live reveal.
  - **Next.** Phase 12 (IAP infrastructure, sandbox only).
- **2026-12-13: Owner decisions, internet and advertising (D-067, D-068).**
  - **Internet required to play.**
    - Reachability probe (`generate_204`, no identifiers).
    - Gate on every level start, retry, next, challenge and crate.
    - 5 s grace during play, then the CONNECTION LOST overlay. The attempt
      is kept intact.
    - Launch check on the hub; release `INTERNET` permission.
  - **Verified** on the emulator with real network changes (Wi-Fi off with
    data on, both off, airplane mode), driven by
    `scripts/device/connectivity_drive.sh`.
  - **Advertising.** All ad work suspended by the owner. The Phase 11 code
    is kept, release shows no ad actions, and the variable policy is
    recorded for later.
- **2026-12-13: Phase 12 (D-066).** Purchase ledger (save v8), verified
  delivery, lifecycle services, debug test store, Store ENERGY PACKS
  (hidden without a store), restore, and Remove Ads suppressing
  interstitials.
  - **Owner actions.** Products, plugin and billing permission, a
    verification server.
  - **Next.** Phase 13 (analytics interface, no external telemetry).
- **2026-12-14: Phase 16, 10,000-level campaign (D-070), in progress.**
  - **Committed** (`2595556`): segmented architecture, lazy loading,
    save compatibility (100→101), generator, validator, milestones, map
    sector bar and world picker, the world-scoped lab, and segments 2–17.
  - **Since then:**
    - Shared place labels.
    - Economy audit: `docs/LONG_TERM_ECONOMY_REPORT.md`, no economy change.
    - Emblems.
    - Booster tests on representative levels.
    - `tool/measure_campaign.dart`.
    - Progress-only rebuilds of the progress view and the celebration gate.
    - Emulator test `integration_test/phase16_campaign_test.dart`, with
      101 and 2101 passing.
    - Docs: `CAMPAIGN_GENERATION_10000.md`,
      `CAMPAIGN_WORLD_PROGRESSION.md`, D-070.
- **2026-12-14: Phase 16 complete.** All 100 segments generated (one
  reaped shell, no loss); `validate_campaign_v2 --all` PASS with 10,000
  unique fingerprints; determinism checks clean; 950 tests; emulator wins
  at 101, 2101, 5001, 7501 and 10000; release APK 57.1 MB (+2.68 MB).
  Last-level victory button now reads DONE.
  - **Next.** Phase 14 (production QA, profile-mode performance), then
    Phase 15 (release readiness).
- **2026-12-14: Phase 14 (D-071).** 956 tests, 96.0 % coverage, all 12
  device suites on the emulator, and profile frame timings (no 60 FPS
  claim; the emulator raster path dominates). Fixed the sector card
  overflow (a Phase 16 regression), the final-level DONE label and the
  frozen rank ladder. Added `ProdProfile.seedSeen` to the device tests.
  - **Next.** Phase 15 (release readiness, no publishing).
- **2026-12-14: Phase 15.** Release signing now reads `android/key.properties`
  (no key on this machine, so builds are debug-signed). Release AAB is
  55.9 MB. Target API 36 meets Play's 2026 rule. Wrote store listing
  drafts, the compliance review and the owner checklist. Nothing was
  published.

## Phase 17 (owner brief, D-072)

Resume point: the checkpoint table in `docs/DEVELOPMENT_ROADMAP.md`.

- **2026-12-14: 17.0 audit.** Baseline at `0b68a62`: format, analyze and 956
  tests green. OPPO A72 not connected; hardware queue above stays pending.
- **2026-12-14: first checkpoint.** §26 Expanded Device Universe (20
  devices, unlocks from level 250, board variants), Journey Rewards, Daily
  Power Spin, save v9, Home Journey card and Spin entry, difficulty audit
  (analysis only), Phase 17 economy report. 1,041 tests.
- **2026-12-14: checkpoints 2–5.** Album NEW markers and CIRCUIT COMPLETE
  victory (`189b5ba`), device voices (`b89f50c`), Power Deals in the test
  store and the cosmetics proposal (`fa9bb59`), device-review fixes and the
  Phase 17 device evidence run (`9d4b03e`). Emulator: showcase 4/4, perf
  compared with the baseline (no measurable regression), release APK built.
- **2026-12-14: continuation (owner decisions, D-073).** P9 applied to 57
  levels (`71b64ea`); Looks shop, save v10 and Profile redesign
  (`7206da6`); board feel (`5ec065a`); reward motion (`8f9e32c`); Home
  shine and frame (`0e4d570`); ambient backdrop (`07333a0`); device-review
  fixes and the looks device test (`cadd1e6`); economy re-run (`464ef05`);
  art direction (`4d15f28`); crate burst cue (`a9e6b43`); shine perf
  (`8439ad1`); event card motion (`1c74af6`); single-save CLAIM ALL
  (`176b7ce`); recording tour (`5b28d56`); release APK 56.7 MB. Report:
  `docs/PHASE17_CONTINUATION_REPORT.md`.
- **Resume point:** Phase 17 is delivered on the emulator. Waiting for the
  owner: P2, funded illustration, OPPO reconnection. OPPO hardware queue
  (test id, `--keep-app-running`): `phase17_showcase_test`,
  `phase17_looks_test`, profile-mode `phase5_5_perf_test`, device voices
  and crate chime on the speaker, Spin wheel at 60 Hz, rapid taps, memory.
- **2026-12-14: Phase 18 (owner master prompt, AI art approved).** Art
  set and pipeline (`2bbe1a3`), island Home and Ohmi (`31987d6`),
  illustrated devices (`c642e75`, `e1c9d52`), world islands (`7330d9b`),
  boosters (`2cf4b63`), mascot reactions (`bfd28d2`, `db2d29f`), crates
  (`12dfe27`), music (`2906452`), large text (`b261b44`), celebrations and
  campaign recommendations (`de63983`), lives refill and daily gift plus
  asset brief (`9cd3ddc`), tokens and tour (`dd7795f`, `0e64392`), docs.
  1,098 tests. Release APK 62.4 MB, debug-key signed. Emulator unstable
  (D-076): device captures of Home, map and devices only.
- **2026-12-15: Phase 18 hardware validation (OPPO A72, owner update).**
  Art direction provisionally approved by the owner. Median cold start
  556 ms; Home 170 MB PSS (release); no crash in 14 min of recorded play;
  the emulator raster crash is not reproduced on hardware. Fixed a
  lifecycle crash during app teardown. Recordings 2–6 and 15 under
  `build/evidence/phase18/hardware/video/`.
- **2026-12-16: Phase 18.11 game feel and emotional polish (owner
  prompt, no phone).** Victory treatments by difficulty, failure panel,
  living Home, map landmarks and milestone tiers, Ohmi reactions at
  celebrations and crates, booster tray and next-device fixes (commits
  `2ba1aaa`…`1da16cc`, D-077). 1,139 tests. Host-render evidence in
  `build/evidence/phase18_final_refinement/`. Release APK
  `…phase18_11_1da16cc…DEBUG-KEY-SIGNED_not-for-store.apk`. The emulator
  recordings were stopped for low host memory.
- **2026-12-16: 18.11 owner-review corrections.** Victory direction
  approved. World and sector celebration art, a reduced-motion
  celebration fix, failure copy, full-screen evidence from real play
  (`4e8a5da`, `7030564`). 1,153 tests. APK `…phase18_11_7030564…`.
  Stopped for owner review.
- **2026-12-17: Phase 18 final emulator QA.** Next-device line fixed at
  360 dp (`76d8bb5`); the test harness now reports the phone size to
  `MediaQuery` (`1e6588e`); QA suite and runner (`c454c60`). Emulator
  runs blocked by host memory (0.36–0.52 GB free with the 4 GB guest).
  1,155 tests.
- **2026-12-19: Phase 18 final emulator QA completed.** With host memory
  freed, 22 emulator scenes ran: 120 checks passed, 0 failed, eight
  recordings. Fixed: victory stars over the board on phones with insets
  (`a424e07`), last-life failure copy (`0776dcb`). QA tooling: audio,
  lives timing, interrupted celebrations, batch driver (`99886e8`,
  `a675e62`). 1,162 tests. APK `…phase18_qa_99886e8…`. Stopped for owner
  review; nothing pushed.
- **Resume point (18.11):** with the emulator closed, build once
  (`flutter build apk --profile`), then boot `Pixel_10_API_37` cold and run
  `bash build/art18/emu_scene.sh <scene> <light|dark>` one at a time:
  showcase, victory_normal/hard/super_hard, failure, home, map, crate,
  device_sector, world, gameplay (`--dart-define=MINUTES=2`). Then the
  OPPO A72 queue below when the phone is back.
- **Resume point:** reconnect the OPPO A72, start
  `build/art18/keepawake.sh` in the background, then run
  `bash build/art18/hw_scene.sh <scene> <light|dark>` one at a time for
  store, spin, crate, device_sector, world, journey; the showcase and
  Light/Dark tours with target `integration_test/phase18_recording_test.dart`;
  then `flutter drive --profile` `phase5_5_perf_test` for frame timing
  (`docs/PHASE18_PERFORMANCE_REPORT.md` §3.4). Runner scripts live in
  the gitignored `build/art18/`.
- **Phase 18B (2026-12-19):** implemented on `feature/phase-18-premium-quality`
  (`docs/PHASE18B_REPORT.md`), last code commit `d559b98`; not pushed, Phase 19
  not started. Emulator scenes: build once with the emulator closed
  (`flutter build apk --profile -P snapTestId=true -t
  integration_test/phase18_hardware_scenes_test.dart`, copy to
  `build/qa_apk/qa_scenes18b.apk`), stop the Gradle daemon (≈2 GB), boot
  `Pixel_10_API_37`, then `bash build/art18/emu_scene_18b.sh <scene>
  <light|dark>`; the scene is chosen at run time through
  `debug.snapqa.scene`. **Resume point:** owner review on a phone (checkpoint
  in the report §8), then the art and audio in `docs/PHASE18B_MISSING_ASSETS.md`.
- **Phase 18C (2026-12-19):** partially implemented on
  `feature/phase-18-premium-quality` (`docs/PHASE18C_REPORT.md`), last code
  commit `d7983fa`; not pushed, Phase 19 not started. Resume point: the
  open items in `docs/PHASE18C_REMAINING_WORK.md` (P1: Surge crate and
  physical-device review; then Ohmi pose art with an image reference).
- **Phase 18C Part 2 (2026-12-19):** implemented on
  `feature/phase-18-premium-quality` (`docs/PHASE18C_PART2_REPORT.md`),
  last code commit `8f22701`; not pushed, Phase 19 not started. Recording:
  build `build/qa_apk/qa_scenes18c2.apk` (profile, `-P snapTestId=true`,
  scenes target), then `bash build/art18/emu_scene_18c2.sh <scene>
  <light|dark>` one scene per run (captures audio; aborts a scene that
  has not started in 180 s; restart the emulator if Impeller reports a
  0×0 max texture). Resume point: owner review of the release APK on a
  phone; reference-based Ohmi poses and 768 px worlds when a suitable
  generator or source files are available.
- **Phase 18D (2026-12-20):** implemented on
  `feature/phase-18-premium-quality` (`docs/PHASE18D_REPORT.md`), last code
  commit `79b189b`, release APK at `5aec1ec`; not pushed, Phase 19 not
  started. The OPPO was never connected, so no physical step ran.
  Recording: `build/qa_apk/qa_scenes18d.apk`, then `bash
  build/art18d/emu_scene_18d.sh <scene> <light|dark>` (`APK=` and `E=`
  override the APK and output folder). Cold-restart the emulator about
  every 10 launches, or as soon as a launch aborts or a capture goes
  black. Resume point: connect the OPPO and follow
  `docs/PHASE18D_DEVICE_VALIDATION.md` (signature check, `install -r`,
  baseline, performance, 15–20 min session, audio and haptics).
- **Phase 18D Part 2 (2026-12-20):** closed (`docs/PHASE18D_PART2_REPORT.md`).
  Performance commits `c1e5d58`, `97b22dd`, `f9c6f13`, `36c510d`; device
  tests `02f9c95`; release `02f9c95` installed by the owner. Remaining
  physical work is deferred by the owner; scripts in `build/p2/`
  (`pipeline.sh`, `pipeline_b.sh`, `matrix3.sh`) and the checklist in
  `docs/PHASE18D_PART2_DEVICE_VALIDATION.md`.
- **Phase 18E (2026-12-20):** implemented on
  `feature/phase-18-premium-quality` (`docs/PHASE18E_REPORT.md`, D-093–D-097);
  not pushed, Phase 19 not started, the OPPO not used. Showcase: build
  `build/qa_apk/qa_scenes18e.apk` (profile, `-P snapTestId=true`, target
  `integration_test/phase18e_showcase_test.dart`), then
  `bash build/phase18e/tools/run_all.sh`; cut with
  `python build/phase18e/tools/cut_clips.py build/evidence/phase18e/showcase`
  and combine with `python build/phase18e/tools/combine.py
  build/evidence/phase18e/showcase`. The scrcpy log is timestamped: its
  "Recording started" line is the video's time zero. Resume point: the
  deferred OPPO checklist in the report §13, then a real ad provider
  (owner account, consent) before POWER CHARGE can ship.
