# Phase 17 Report: Premium Commercial Experience (D-072)

_Branch `feature/post-5.5-commercial-development`, local only (no push, no
merge). Baseline `0b68a62`; Phase 17 commits `18375c1` → `9d4b03e` and this
report's docs commit._

> **Superseded in part.** The owner's continuation decisions (D-073) closed
> the checkpoints this report left partial or not started (17.1, 17.2,
> 17.3, 17.4, 17.7, 17.9, 17.10). Current status, evidence and open items:
> `docs/PHASE17_CONTINUATION_REPORT.md`.

## 1. Summary

Phase 17 adds the retention and collection layer the owner brief asked for:
- **Expanded Device Universe:** 20 original devices.
- **Journey Rewards.**
- **Daily Power Spin.**
- **Device Collection Album:** NEW markers and a NEW count on the DEVICES tab.
- **CIRCUIT COMPLETE victory:** Hard and Super Hard levels get their own treatment.
- **Device voices:** one original voice per new device.
- **Power Deals:** in the isolated test store only.
- **Proposals:** a cosmetics price proposal and a difficulty audit. Both are analysis only.

Every new reward is saved before it is shown. Every one is paid exactly once. Nothing involves real money, ads or a network call.

What this phase did **not** finish is listed in §9. The art direction is not finished, and neither is the overhaul of the living Home or the game feel.

## 2. Checkpoint status (§23)

| Checkpoint | Status |
|---|---|
| 17.0 Audit and device baseline | Done. Baseline: 956 tests green. The OPPO A72 was not connected, so the hardware checks are pending. |
| 17.1 Art direction and asset system | Partial: 20 code-drawn devices plus Journey, Spin and victory art. The illustration needs are in §8. |
| 17.2 Startup and living Home | Partial: Journey card and Spin entry on Home. Startup is unchanged. |
| 17.3 Gameplay animation and feel | **Not started.** The existing board feel is unchanged. |
| 17.4 Victory, reward, transitions | Partial: CIRCUIT COMPLETE burst, Hard and Super Hard prestige, and an event-progress beat. Reward flight and crate are unchanged. |
| 17.5 Journey Rewards | Done |
| 17.6 Daily Power Spin | Done |
| 17.7 Events, profile, achievements | **Not started.** The existing events, profile and emblems are unchanged, apart from the profile counting 30 devices. |
| 17.8 Collection Albums and §26 devices | Done |
| 17.9 Cosmetics, Shop, Power Deals | Power Deals are done (test store only). Cosmetics are a **proposal awaiting the owner**. |
| 17.10 Audio, haptics, performance | Device voices done. Performance measured (§6). Haptics are unchanged. |
| 17.11 Regression and commercial review | Done on the emulator. The OPPO run is pending. |

## 3. Features

### 3.1 Expanded Device Universe (§26)

There is one device per world. Each family has five:

| Family | Devices |
|---|---|
| Battery | Charging Station, Capacitor Bank, Relay Satellite, Fusion Reactor, Infinity Core |
| Fan | Electric Motor, Mining Drill, Wind Turbine, Maglev Gyro, Plasma Turbine |
| Robot | Helper Drone, Robot Arm, Solar Rover, Maintenance Mech, Star Shuttle |
| Lamp | Holo Sign, Tesla Coil, Plasma Globe, Quantum Computer, Precision Laser |

Each device has code-drawn powered, unpowered and fault states, its own activation motion, a description, an album card and an original voice.

A device is collected by completing level `500·w + 250`. The first one arrives at level 250, so levels 1–100 never show one.

The devices are **visual variants** of the four engine receiver kinds:
- Level data, solutions, move budgets and the solver are untouched.
- `assets/levels/` is byte-identical to the baseline.
- `generate_campaign.dart --check` reproduces the original campaign.

A board receiver shows a deterministic mix of its original model and the variants unlocked by that level number. Daily challenges and levels up to 250 keep the original look.

Unlocks celebrate through the existing milestone overlay, now with the device's own voice. They also appear on a Journey node and in the Album.

### 3.2 Journey Rewards (§11)

A node every 10 levels is computed on demand. It scales to 10,000 levels without building widgets for them: the list is lazy with a fixed extent.

| Node | Reward |
|---|---|
| Every 10 levels | 10 coins |
| Every 50 | A booster plus 10 coins |
| Every 100 | 60 coins plus a Hint |
| Every 500 | 150 coins, a Hammer and a Free Turn |

- **Total over 10,000 levels:** 16,800 coins and 220 boosters.
- **Claims:** CLAIM ALL is one saved change, with transaction ids `journey:<level>:<i>`.
- **No retroactive rewards:** the v9 save upgrade settles every node the player had already passed as "reached earlier".

### 3.3 Daily Power Spin (§12)

There is one free spin per local day, on eight sections with published odds:

| Prize | Odds |
|---|---|
| 40 coins | 25 % |
| Hint | 15 % |
| Undo | 15 % |
| Lives refill (40 coins if lives are full) | 10 % |
| Shuffle | 12 % |
| Free Turn | 8 % |
| Hammer | 10 % |
| Energy Crate (60 coins + Hint) | 5 % |

The draw is sampled with an injected RNG, then paid and saved **before** the wheel turns. The wheel lands on the saved section, and SKIP shows the same prize.

| Abuse case | Result |
|---|---|
| Clock moved back | No extra spin |
| Relaunch the app | No extra spin |
| Claim the same day twice | No extra spin |

There is no stake, purchase or ad. The sheet says so.

### 3.4 Album, victory, Power Deals

- **Album:** two series, Original and World. Collected devices show NEW until opened, and the DEVICES tab shows the NEW count. Unlock levels are named.
- **Victory:** an energy burst and an original CIRCUIT COMPLETE plate.
  - Hard: amber HARD LEVEL ribbon on advanced-class levels.
  - Super Hard: red SUPER HARD LEVEL ribbon with extra arcs on expert-class levels.
  - The class is taken from the level's shipped difficulty only, and there are no new rewards.
  - The real progress of a running event shows briefly. Everything stays skippable, and settlement is unchanged.
- **Power Deals:**
  - Two coin bundles (provisional: 2,000 and 5,000), marked `isPowerDeal`.
  - They rotate on fixed three-day windows that are the same for everyone, and the card shows the real time left.
  - The price shown is the store's own. There are no crossed-out prices, percentages or "free" labels.
  - Delivery uses the existing verified flow.
  - Release builds have no store, so deals exist only in the debug test store, labelled TEST STORE.

## 4. Tests

The suite has **1,051 tests** (956 at the baseline).

| Area | Tests |
|---|---|
| Device unlocks, board variants, voices | `test/game/phase17/device_unlocks_test.dart`, `device_voices_test.dart`, `test/game/board/sig_device_expansion_test.dart` |
| Journey config, claims, no retroactive rewards | `test/game/phase17/journey_rewards_test.dart` |
| Spin odds, single spin, clock rollback, lives-full fallback | `test/game/phase17/power_spin_test.dart` |
| Save v9 migration, fixture round trip, invalid data | `test/game/phase17/save_v9_test.dart`, `test/game/save/*` |
| Prestige rule and victory overlay | `test/game/phase17/level_prestige_test.dart` |
| Power Deal schedule and catalog | `test/game/phase17/power_deals_test.dart`, `test/features/purchases/purchase_flow_test.dart` |
| Widgets: Journey claim all, spin saves first, skip, album NEW | `test/features/phase17/*` |
| Difficulty audit tool | `test/tool/difficulty_audit_test.dart` |
| On the emulator (isolated profile) | `integration_test/phase17_showcase_test.dart`: 4 of 4 pass |

Final gates:

| Gate | Result |
|---|---|
| `dart format --set-exit-if-changed` | 0 changed |
| `flutter analyze` | No issues |
| `flutter test` | All tests pass |
| `generate_campaign.dart --check` | Reproducible |
| `assets/levels` diff against baseline | None |
| Android manifest and platform config | Unchanged (INTERNET permission only) |

## 5. Visual evidence

All evidence is in `build/evidence/phase17/` (gitignored). It was captured on the Pixel 10 API 37 emulator.

| Capture | Files |
|---|---|
| Home, light and dark | `01_home_light.png`, `02_home_dark.png` |
| Journey, before and after claiming | `03_journey.png`, `04_journey_claimed.png` |
| Spin | `05_spin_ready.png`, `06_spin_turning.png`, `07_spin_reveal.png` |
| Album and device detail | `08_album_original.png`, `09_album_world_series.png`, `10_device_detail.png` |
| Power Deal (test store) | `11_store_power_deal.png` |
| Profile | `12_profile.png` |
| Victories | `v_{normal,hard,super_hard}_*`: board, four sequence frames and results, for levels 261 (easy), 268 (advanced) and 269 (expert) |
| Device contact sheets | `devices/sheet_{light,dark}_{0..3}.png` |
| Recording | `gameplay_recording.mp4`: the automated device run |

## 6. Performance (measured on the emulator, not on hardware)

`integration_test/phase5_5_perf_test.dart` ran on the same emulator for two commits: the baseline `0b68a62` and Phase 17. Both were debug builds.

| Scenario | Total frame p95, baseline | Total frame p95, Phase 17 |
|---|---|---|
| Home idle | 55.7 ms | 47.8 ms |
| Board small (level 1) idle | 36.5 ms | 41.2 ms |
| Board 7×7 idle | 40.4 ms | 41.3 ms |
| Rapid taps 7×7 | 63.6 ms | 54.1 ms |
| Victory (level 1) | 43.1 ms | 41.3 ms |
| Map scroll | 35.7 ms | 31.0 ms |

The differences go both ways (the small board is 4.7 ms slower; most scenarios are faster) and are within run-to-run noise on a software-rendered emulator. There is no measurable regression from the Home Journey card, the Spin entry or the victory overlay.

These debug-build emulator numbers do **not** describe phone performance. The OPPO profile and release-mode timing are still pending (§9). Raw figures are in `build/evidence/phase17/perf_*.txt`.

- **Release APK:** 56.1 MB universal. The Phase 15 AAB was 55.9 MB.
- **New audio:** about 1 MB of device voices, which load lazily, so start-up warm-up is unchanged.

## 7. Economy and difficulty findings

- **Economy** (`docs/PHASE17_ECONOMY_REPORT.md`): Journey and Spin raise lifetime earnings by about 13–30 % (an upper bound). The levers are versioned config.
- **Cosmetics** (`docs/PHASE17_COSMETICS_PROPOSAL.md`): 48 coin-only items worth 130,400 coins. They reduce, but do not solve, late-game accumulation. **Awaiting owner approval.**
- **Difficulty** (`docs/PHASE17_DIFFICULTY_AUDIT.md`, analysis only, no level changed):
  - Solution length is flat at about 15–17 taps.
  - Budget pressure is constant (0.81, slack 3).
  - The same 10-level wave repeats.
  - **57 levels** have a proven optimum far below their stored solution. 21 of them are among the 62 budget-exhausted levels. Level 2,060 is stored at 28 taps and solves in 7.
  - Proposal P9 (re-derive the budgets or regenerate) needs an owner decision.

## 8. Assets and licences

Every Phase 17 asset is original:
- The device, Journey, Spin and victory art is code-drawn.
- The 20 `dev_*.wav` voices are synthesised by `tool/audio/generate_sfx.py` from its own primitives with a fixed seed.

These are recorded in `docs/ASSET_INVENTORY.md`. No third-party or AI-generated files were added, and there are no placeholder files.

The logo and `design-references/` are untouched. The untracked owner folders `design-references/branding/intro-v2/` and `design-references/milestone-celebrations/` were left as they were and not committed.

**Illustration needs:** a premium hand-illustrated look for the board themes, world skins and a living Home backdrop would need an artist. That is a paid service and an owner decision.

## 9. Still open

### Not done in this phase

- 17.3 gameplay feel.
- 17.7 events, profile and achievements.
- The startup part of 17.2.
- Reward flight and crate polish from 17.4.
- The cosmetics implementation, which waits for approval.

### Hardware

These checks need the OPPO A72 (`97dc1f89`), which was not connected. They use the test id and `--keep-app-running`:
- The Phase 17 showcase.
- Performance in profile mode.
- Device voices on the phone speaker.
- The Spin wheel at 60 Hz.

### Publication blockers (unchanged from Phase 15)

- The owner's upload key.
- Store listings.
- Production IAP products and a server-side receipt verifier.
- A privacy review.
- iOS verification on macOS.
- Live ads remain deferred (D-068).

## 10. Owner decisions needed

1. **Difficulty:** P9 (the 57 levels easier than stored) and P2, in `docs/PHASE17_DIFFICULTY_AUDIT.md`.
2. **Economy:** accept the +13–30 % from Journey and Spin, or reduce it through config.
3. **Cosmetics:** categories, prices, and when World skins unlock.
4. **Power Deals:** bundle contents and real prices before any production IAP.
5. **Artist:** whether to commission illustrated assets (paid).
