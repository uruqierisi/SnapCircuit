# Phase 18F — QA

Everything here ran on the Windows host (`flutter test`) or the Pixel 10
API 37 emulator (`emulator-5554`). Nothing ran on a phone.

## 1. Gates (final commit)

Final run on the host at `51bf40d`, the last code commit
(log: `build/phase18f/gates_final.log`):

| Gate | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed .` | 0 of 708 files changed |
| `flutter analyze` | No issues found |
| `flutter test` | **1,831 passed, 0 failed, 0 skipped**. The 18E baseline was 1,688, so this is 143 more. |
| `dart run tool/generate_campaign.dart --check` | "Reproducible: assets/levels/campaign_v1.json matches." |
| Release isolation | `release_isolation_test` passes, and the `libapp.so` scan in §4 is clean |

An earlier run at `ee948a6` gave 1,830 passed. 51bf40d added the Journey
counter test.

## 2. Tests added or extended in 18F (brief §21)

| Area (matrix) | Tests |
|---|---|
| Rotation, input, propagation, branches, disconnection, multi-device, device states (TEST-002) | `connection_tier_test`, `sig_energy_tiers_test`, `sig_energy_discharge_test`, `sig_device_life_test`, `signature_layout_test` (device size), `sig_frame_decor_test` |
| Victory, coins, zero-coin replay, reset saves, fresh saves (TEST-003) | `coin_counter_presentation_test`, `balance_presentation_test`, `victory_moments_test`, `victory_variant_test`, `sig_victory_prestige_test`, `save_migrations_test`, `save_codec_test`, `save_repository_test` |
| Streak progression, interruption, caps, duplicates, persistence (TEST-004) | `overcharge_streak_test`, `signature_moment_test`, `victory_moments_test`, `home_budget_test`, v12 fixture `v12_overcharge_mid_attempt.json` |
| World progression, first-time celebrations, Journey claims (TEST-005) | `world_power_test`, `island_power_test`, `victory_moments_test`, `sig_hub_test`, `campaign_reset_test` (claims stay claimed) |
| Boosters, lives, retry, migration, resume, reduced motion, themes, layouts, audio prefs, disposal (TEST-006) | `heart_loss_test`, `large_text_layout_test`, `home_budget_test`, `music_scene_test`, `music_test`, `sig_feedback_live_test`, `signature_sound_test`, `gameplay_ohmi_test`, `ohmi_mood_test`, `visual_quality_test`, `visual_quality_wiring_test`, existing booster/lives/retry suites unchanged |
| Release exclusions (TEST-007) | `release_isolation_test` (release never reaches `lib/qa/` or `lib/design_lab/`), `libapp.so` string scan of the release APK (§4) |
| QA build | `qa_presets_test` |

No existing test was weakened. Three were changed on purpose:
`signature_layout_test` (board width floor 85 → 80 % to make room for
larger devices, F-02, plus a new ≥ 25 % device-size test),
`sig_feedback_live_test` (sound variants rotate; assertions as strict),
and the victory prestige test (new reward row import).

## 3. Emulator integration runs (TEST-008)

All runs: `flutter drive -P snapTestId=true --keep-app-running` on
`emulator-5554` only (package `com.elevateurbox.snapcircuit.test`, an
isolated profile), recorded with scrcpy. "Errors" counts
`E/flutter`, `FATAL`, `Exception` and `install failed` lines in the run
(`*.errors.txt`).

| Set | Runs | Target | Result |
|---|---|---|---|
| `after_final/` (final build, comparison scenes) | 11: `cmp_first`, `cmp_rotation`, `cmp_multi`, `cmp_networks`, `cmp_prestige`, `cmp_failure`, `cmp_home_1`, `cmp_home_4`, `cmp_home_11` (dark and light), `cmp_home_31` | `phase18f_compare_test.dart` scenes, run from the `phase18f_final_test.dart` APK | 11/11 "All tests passed", 0 errors |
| `showcase_final/` | 5: `sc_world` (dark, light), `sc_discovery`, `sc_overcharge`, `sc_clutch` (light) | `integration_test/phase18f_final_test.dart` | 5/5 passed, 0 errors |
| `fresh_player_final/` | 1: `fresh_session`, 785 s, level 1 to 18 from an empty save | `phase18f_final_test.dart` | passed, 0 errors |
| `performance/ab/` | 12: 3 scenes × before/final × 2 rounds | both scene APKs | 12/12 passed, 0 errors |
| `before/` (37641f6, for comparison) | the same comparison scenes on the 18E build | `qa_compare18f_before.apk` | 11/11 passed |

Manual runs, also emulator only: the in-place upgrade from the b03d404
release over the 18E reset save (§7), and the QA APK smoke test
(`screenshots/qa_apk/`).

## 4. Release artifact checks

Files in `build/evidence/phase18f/final/` (gitignored, not committed):

| | Release | QA |
|---|---|---|
| File | `snap_circuit_phase18f_51bf40d_release.apk` | `snap_circuit_phase18f_51bf40d_QA_profile_isolated.apk` |
| SHA-256 | `837236ddfc39e03ee32016d1c37b6c68b87f811c156acddf2a898e08e1620db0` | `bd8bc4967fab2929255220b96bb344ee87965f42a8cd34ced8c1617e6df41866` |
| Package | `com.elevateurbox.snapcircuit` | `com.elevateurbox.snapcircuit.test` |
| Version | 0.1.2 (code 3) | 0.1.2 (code 3), profile mode |
| Label, icon | "Snap Circuit" (owner's working-tree label), `res/BW.xml` | "SNAP CIRCUIT TEST" |

Both were built at `51bf40d`, the last code commit. Against the earlier
releases:

- **eeb5e56:** the release differs only in the three `libapp.so` files.
  All 711 zip entries are otherwise byte-identical: resources, manifest and
  signature scheme. The change is the Journey counter hold (F-21).
- **7e4e791:** the release was byte-identical to eeb5e56. The QA preset
  fix touched only `lib/qa/`, which the release never reaches.

The checks below were re-run on the 51bf40d release. Earlier APKs are in
`final/superseded/`.

Checks on the release APK (`apksigner`, `aapt2 dump badging`, unzip):

- **Signing:** the same certificate as the installed b03d404 release
  (SHA-256 `afe24c4c…ff66c008f`), so it installs over it in place.
- **Permissions:** unchanged (INTERNET and the dynamic-receiver
  permission only).
- **Resources:** all 280 `res/` files byte-identical to b03d404.
- **`libapp.so` scan (arm64):** Latin-1 and UTF-16 search, with positive
  controls. The 18E maintenance APK contains RESET CAMPAIGN, RESTORE
  ORIGINAL SAVE and EVERYTHING IS CORRECT (1 each); the 51bf40d release
  contains none of them, no QA strings ("QA build", "Internal QA only",
  "Choosing a preset") and no development-ad strings ("DEVELOPMENT TEST
  AD", "FINISH VIEW"). It does contain the new OVERCHARGE strings (3), so
  the scan reads the right binary.
- **QA APK:** its `libapp.so` (x86_64) contains "QA build" and "Internal
  QA only" once each and no `integration_test` code.

## 5. Fresh player vs private-reset player (CMP-001/002, brief §22)

Profile A (fresh) is the `fresh_session` recording: an empty isolated
save, levels from 1, honest loss, undo, hint and Home visits. Profile B
(private reset) is the owner's situation: progress restarted at level 1,
`rewardedStars` remembers every level paid before (save v11+).

| | Fresh player (A) | Private-reset player (B) |
|---|---|---|
| Coins for a level | first clear pays | only stars never paid before pay (10 each); a level paid in full pays nothing: no "+0", no coin flight, stars and moves show instead (`victory_moments_test`, and the upgrade run in §7) |
| OVERCHARGE streak | from the first clear of level 6 on screen; counts first clears | counts first clears **in the current progress**, so replaying after the reset builds a streak (F-07); grants are off (F-08) |
| Living World | lights as levels are cleared | relights from level 1 as the campaign is replayed (derived from current progress, nothing stored) |
| Energy discovery (level 20 preview, level 21 greeting) | shown on the first clear / first play | shown again, because the stars were reset; replays after that stay quiet |
| Journey Rewards | claims as reached | earlier claims stay claimed, never paid twice (`campaign_reset_test`) |
| Events | first clears count | an old level never counts as new (18E) |

Difference judged acceptable: B sees the presentation moments again but
cannot earn twice. No duplicate-reward path was found in the settlement
review (`git diff 37641f6` of the economy, Journey and POWER CHARGE code:
unchanged apart from the streak).

## 6. QA APK

`lib/qa/qa_main.dart` (F-18): presets for a fresh player, campaign
levels, all eight identities, OVERCHARGE stages and every Living World
milestone, over the real game with simulated ads (POWER CHARGE) and a QA
banner. Installs beside the real app as `com.elevateurbox.snapcircuit.test`
("SNAP CIRCUIT TEST").

## 7. In-place upgrade over the private-reset save (APK, PRES-007)

Emulator only. The base app `com.elevateurbox.snapcircuit` held the
b03d404 release (code 2) on the v11 save made by the 18E maintenance
chain: level 347 reset to 1, coins 12345, Hammer 4, Hint 7, Undo 2,
Shuffle 5, Free Turn 3, lives 5 (`build/evidence/phase18e/maintenance/04_*`).
Screenshots: `build/evidence/phase18f/reset_player/upgrade/`.

1. **Old build, continued play.** Levels 1 and 2 cleared with 3 stars:
   +20 and +10. With first-win coins 20/30/40 and 10 per extra star,
   that is exactly the stars not yet paid (1 and 2 stars before the
   reset). A first clear would have paid 40. Haptics set Off and theme
   set Dark, so the settings check has something to keep.
2. **State before the upgrade:** level 3 next, coins 12375, lives 5
   FULL, 6 stars, Journey 2 / 500 with the level-10 node locked, Power
   Reactor 6 / 56, Energy Collection 10 / 200 (`09`–`14`).
3. `adb -s emulator-5554 install -r …_7e4e791_release.apk`: Success,
   versionCode 3. No uninstall, no data clear.
4. **After the upgrade** (`21`–`24`, `cmp_settings_journey_events.png`):
   - Home on PLAY · LEVEL 3; coins 12375; lives 5 FULL; 6 stars.
   - Settings: Dark and Haptics Off kept.
   - Journey unchanged; both events at the same charge.
   - No maintenance screen, no new-player state, no error in logcat.
5. **Continued play on 18F** (`26`, `30`, `31`):
   - Level 3 (3 stars, already paid in full) paid nothing; the result
     shows "STARS 3 / 3" instead of coins.
   - Level 4 paid +20, again only the two unpaid stars.
   - Store shows Undo "Owned 2" (`28`); level 5 shows Hint 7 (`31`).
     Both match the 18E inventory. Hammer, Shuffle and Free Turn are
     still level-locked, so their counts are not on screen; the v11 → v12
     migration tests cover them.

The save migrated in place from v11 to v12. The release is not
debuggable, so the file was not read directly; the migration itself is
covered by `save_migrations_test`.

**Which release this covers.** The upgrade ran with the 7e4e791 release.
Since then, `git diff 7e4e791..51bf40d` changes three files under `lib`
and nothing under `android`, `ios`, `assets` or `pubspec.yaml`:

- two files under `lib/qa/`, which the release never reaches;
- the display-only counter hold in `sig_journey_screen.dart`.

Save loading, migration, settlement and the economy are identical, so the
upgrade result holds for the 51bf40d release. That APK was not itself
installed over the reset save.
