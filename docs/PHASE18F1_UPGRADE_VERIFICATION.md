# Phase 18F.1 — Exact final APK upgrade verification (brief §20)

All runs used the emulator only (`emulator-5554`, Pixel 10 API 37, cold-booted
on 2026-12-23). The owner's phone was not touched, and nothing was installed on
any physical device.

## Final artefact (32fe484) and the repeated checks

Production code changed after the full run below (0cf6eb2), so the
release was rebuilt and the affected checks were repeated (brief §20
"redo if production code changes"): first on 5fa1f02 (SHA-256
`9cfe5480…08c51`, evidence `upgrade/redo_9cfe5480/`, same results), then
again on 32fe484 after review pass 2 changed the victory meter fade
(G-33). The table below is the 32fe484 run.

| | |
|---|---|
| File | `build/evidence/phase18f1/final/snap_circuit_phase18f1_32fe484_release.apk` |
| SHA-256 | `ee0f34a22ca8e9a9dcfce449553e5707d2d1eaecabce972fcc5b9cdf41ca8eba` |
| Package / version / label | `com.elevateurbox.snapcircuit`, 0.1.3 (code 4), "Snap Circuit" |
| Signer | `afe24c4c…c008f`, unchanged |
| Debuggable / markers | no / none (`apk_check.py --expect-clean`) |
| QA APK | `snap_circuit_phase18f1_32fe484_QA_profile_isolated.apk`, SHA-256 `b10a3a2ed5fd68286948e14bbf4c87da3a8cc7219409982672be00e5d4c5ec94`, `.test` package, QA markers present as intended |

**What changed since 0cf6eb2 (production):**
- the Home save-recovery notice (G-28, G-30);
- the reward-reveal guard timer (G-29);
- the Option B day cap when the clock moves back (G-31);
- the victory band (G-32);
- the victory meter fade (G-33).

The save format, codec and migrations are unchanged (still v12).

**Repeated** on a cold-booted emulator with
`build/phase18f1/tools/upgrade/verify_final.sh`. Evidence:
`build/evidence/phase18f1/upgrade/redo_ee0f34a2/scenario_{A,B,C}/`. Each
scenario ran the same seed → old release → `install -r` chain as below,
then:
- launched the final build;
- took three Home shots across the 12 s window in which a recovery notice
  would show;
- force-stopped and relaunched;
- scanned logcat.

| Scenario | Old → final Home | Recovery notice | Logcat errors |
|---|---|---|---|
| A (b03d404, v11 reset save) | level 3, 12,375 coins, 6 stars, 4 lives with the timer still running, Dark: identical after the upgrade; at the relaunch the running life timer had completed (5 FULL) | none (normal load) | 0 |
| B (51bf40d, v12 progress) | level 57, 12,345 coins, 111 stars, Journey "2 rewards ready", OVERCHARGE Energized, Dark: identical | none | 0 |
| C (fresh install) | level 1, 200 coins, 5 lives FULL, Light | none | 0 (the strict grep matched 2 launcher debug lines, `sectionName: F`, not app output) |

**Not repeated on the release:** playing levels, Journey CLAIM ALL, the
replay payouts and the booster counts from the full run below. The game
code they exercise is unchanged, except the victory band and meter fade (G-32, G-33).
The same commit's QA-scene recordings play levels on the final code
(`RECORDING_VALIDATION`).

---

*The sections below are the full run on the superseded 0cf6eb2 release.*

## The tested artefact

| | |
|---|---|
| File | `build/evidence/phase18f1/final/snap_circuit_phase18f1_0cf6eb2_release.apk` |
| SHA-256 | `24b69228066e56f1cfb572445942aa647b4a2a23ac371d93d0ff56c408292acc` |
| Commit | `0cf6eb2`, the owner's working-tree label change in `android/app/build.gradle.kts` included, as in 18F |
| Package | `com.elevateurbox.snapcircuit` |
| Version | 0.1.3, versionCode 4 (G-24) |
| Label | "Snap Circuit" |
| Signer | `afe24c4c3fd8fe8354db7bc5368a151fecf96228325a39d420eb0d3ff66c008f`, the same as the b03d404 and 51bf40d releases |
| Debuggable | no |
| Permissions | `INTERNET` and the framework's own receiver permission, the same as 51bf40d |
| Compiled-in markers | none (see below) |
| Difference from 51bf40d | `AndroidManifest.xml` (version), the §13 SFX files, `libapp.so`; all 280 `res/` files (icon included) byte-identical |

The release was checked with `build/phase18f1/tools/apk_check.py`. The tool
scans `libapp.so` in every ABI, in Latin-1 and UTF-16, for strings and type
names that belong only to:
- the QA app (`SNAP CIRCUIT · QA build`, `QaPreset`, `qa_presets`, …);
- the maintenance tool (`Keep the reset?`, `EVERYTHING IS CORRECT`,
  `MaintenanceScreen`, …);
- development ads (`DevAdService`, `NOT REAL ADS`, `SIMULATED VIDEOS`);
- the design lab (`DesignLabApp`, `LabScreen`).

The release contains **none**. The 51bf40d release still contained the
simulated-ad notice text, compiled in but never shown, because a release has
no ad service. Since `0cf6eb2` the notice is gated on `kReleaseMode` and
tree-shaken out.

**Visible exclusions:**
- no debug banner;
- no QA, lab, reset or maintenance entry on Home or in Settings (screenshots
  `scenario_*/10_final_home.png`, `11_settings.png`);
- POWER CHARGE has no simulated provider in release.

The same scan finds every marker in the QA APK, which shows that the check
works.

## How the old saves were made

These are local tools under `build/phase18f1/tools/upgrade/`, gitignored and
never delivered. A seeder app was built **inside a git worktree of the baseline
commit**, so the save is written by that commit's own codec. It was built with
the same application id and signing key, so the old release installs over it
with `adb install -r` and keeps the data.

| Scenario | Baseline | Save | Made by |
|---|---|---|---|
| A | b03d404 release, code 2 (built from a worktree at b03d404) | **v11**: owner-like player at level 347 (stars 1–3 on every level, 12345 coins, Hammer 4, Hint 7, Undo 2, Shuffle 5, Free Turn 3, Journey claims), **private reset** with the production `CampaignReset.apply` of that commit, then continued play: levels 1–2 replayed with 3 stars (+30, unpaid stars only). Dark theme, haptics off. | `seed_a.dart` |
| B | 51bf40d release, code 3 (the 18F delivery APK, SHA `837236dd…`) | **v12**: level 57, the same wallet and boosters, Journey through 20 plus 30 claimed (40 and 50 reached but unclaimed), Power Reactor 9 stars this week, Overcharge streak 3 / best 6, milestone celebrations already seen. Dark theme, haptics off. | `seed_b.dart` |
| C | none | fresh install | — |

Seeder certificates and version codes match their baselines (`apksigner`,
`aapt2`).

## Scenario A — b03d404 + v11 private-reset save → final

The evidence is in `build/evidence/phase18f1/upgrade/scenario_A/`.

1. **Old release on the seed** (`01_old_launch.png`): PLAY · LEVEL 3; 12375
   coins; 6 stars; 4 lives with the timer running (00:39); dark theme.
2. **Upgrade:** `adb install -r` of the final APK succeeded with versionCode 4.
   `firstInstallTime` was unchanged; there was no uninstall and no data clear.
3. **After the upgrade** (`10`–`12`):

| Check | Before (b03d404) | After (final) |
|---|---|---|
| Current level | 3 | 3 |
| Coins | 12375 | 12375 |
| Stars | 6 | 6 |
| Lives / timer | 4, next in 0:39 | 5 FULL (the timer completed across the update) |
| Theme / haptics | Dark / Off | Dark / Off |
| Undo (Store) | — | Owned 2 |
| Maintenance or reset UI | — | none |
| Errors in logcat | — | none |

4. **Gameplay after the upgrade** (`13`–`17`), played with real taps:
   - **Level 3:** paid 3 stars before the reset. Cleared with 3 stars, it paid
     **nothing** and showed STARS 3 / 3, with no "+0".
   - **Level 4:** paid 1 star before. Cleared with 3 stars, it paid **+20**,
     only the two unpaid stars (12375 → 12395).
   - **Level 5:** the toolbar shows **Hint 7**, matching the seed.
   - Hammer, Shuffle and Free Turn are still level-locked at level 5, so
     their counts are not on screen. The v11 → v12 migration tests cover
     them, and Scenario B shows all five on screen.
5. **Afterwards** (`19`–`21`):
   - Home on PLAY · LEVEL 5; 12395 coins; 12 stars.
   - Journey 4 / 500, with the level-10 node not reached.
   - Power Reactor 6 / 56: this week's stars from levels 3 and 4.

## Scenario B — 51bf40d + v12 progress → final

The evidence is in `build/evidence/phase18f1/upgrade/scenario_B/`. A first
attempt is kept in `scenario_B_attempt1/`: its seed lacked the "celebrations
seen" state, so the old release queued ten milestone celebrations. The seed
was fixed and the scenario rerun.

| Check | Before (51bf40d) | After (final) |
|---|---|---|
| Current level | 57 | 57 |
| Coins | 12345 | 12345 |
| Stars | 111 | 111 |
| Lives / timer | 4, next in 0:40 | 5 FULL (timer completed) |
| Undo / Hint / Free Turn / Hammer / Shuffle | 2 / 7 / 3 / 4 / 5 | 2 / 7 / 3 / 4 / 5 |
| Journey | 2 rewards ready (40, 50); 20 and 30 claimed | the same |
| Overcharge | Energized (streak 3) | Energized (streak 3) |
| Power Reactor | — | 9 / 56, 8-star crate openable |
| Theme / haptics | Dark / Off | Dark / Off |
| Errors in logcat | — | none |

- **Journey, no duplicates** (`16`–`19`): CLAIM ALL paid **+20 coins and
  +1 Undo**, once (12345 → 12365). After a force-stop and cold relaunch:
  - coins are still 12365;
  - 40 and 50 show CLAIMED, as do 20 and 30;
  - the next reward is level 60;
  - nothing is offered again.
- **Gameplay** (`20`, `21`): level 57 was solved with real taps, 12 / 15
  moves and 3 stars.
  - It was a first clear, so it paid **+40** (12365 → 12405).
  - Overcharge streak 3 → 4 ("High Voltage"). No Hint was granted, because a
    grant needs five wins.

## Scenario C — fresh install

The evidence is in `build/evidence/phase18f1/upgrade/scenario_C/`.

- The app was installed after an uninstall on the emulator.
- **Boot:** the studio splash, then Home within about 5 s.
- **Home:** PLAY · LEVEL 1; 200 coins; 5 lives FULL; 0 stars; the system
  (light) theme.
- **Level 1:** solved with a real tap, 3 stars, **+40** (200 → 240), with
  the "First circuit live" Living World line.
- No errors in logcat.

## Not covered here

- **The owner's real save on the OPPO.** It was not touched. The owner
  checklist covers installing over it.
- **Cosmetics.** Neither seed owned a Look, so no owned or equipped Look was
  carried across. The cosmetics part of the save is covered by
  `save_migrations_test` and the save codec round-trip tests.
- **The Hammer, Shuffle and Free Turn counts in Scenario A.** They are not
  visible before levels 8, 12 and 15. The migration tests cover them, and
  Scenario B shows them on screen for a v12 save.
- **Overcharge grants after upgrade from a reset save.** Reset players have a
  non-zero reward baseline, so they never receive grants. `first_b` (QA)
  and the unit tests cover this; it was not repeated on the release.

If production code changes after `0cf6eb2`, this verification must be
repeated with the new APK.
