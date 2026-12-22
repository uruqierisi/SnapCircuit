# Phase 18F — QA

Everything here ran on the Windows host (`flutter test`) or the Pixel 10
API 37 emulator (`emulator-5554`). Nothing ran on a phone.

## 1. Gates (final commit)

«PENDING: format / analyze / test counts / campaign check»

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

«PENDING»

## 4. Release artifact checks

«PENDING»

## 5. Fresh player vs private-reset player (CMP-001/002, brief §22)

Profile A (fresh) is the `fresh_session` recording: an empty isolated
save, levels from 1, honest loss, undo, hint and Home visits. Profile B
(private reset) is the owner's situation: progress restarted at level 1,
`rewardedStars` remembers every level paid before (save v11+).

| | Fresh player (A) | Private-reset player (B) |
|---|---|---|
| Coins for a level | first clear pays | levels paid before pay nothing; no "+0", no coin flight; stars and moves show instead (`victory_moments_test`) |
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
