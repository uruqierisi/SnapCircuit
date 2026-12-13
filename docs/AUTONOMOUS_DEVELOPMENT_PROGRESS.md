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
| 9 Dailies and streak | Not started | — | |
| 10 Events, Reactor, Crates | Not started | — | |
| 11 Ads abstraction | Not started | — | |
| 12 IAP infrastructure | Not started | — | |
| 13 Analytics interface | Not started | — | |
| 14 Production QA | Not started | — | |
| 15 Release readiness | Not started | — | |

## Hardware queue (run when the OPPO is connected)

1. Phase 6 audio. Run `phase5_5_perf_test` in profile on `97dc1f89`, with the
   flags above. Compare rapid taps against `rapid_taps_…_no_audio` (Phase 5.5
   OPPO baseline: raster p95 44.4 ms with sound, 21.1 ms without).

2. Phases 7–8 visual review on the phone: hub, Store, confirm sheet,
   Profile and device detail (`phase5_5_screens_test`, same flags).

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
