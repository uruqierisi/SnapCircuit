# Phase 18.11: Final Game Feel and Emotional Polish (report)

_Branch `feature/phase-18-premium-quality`, 2026-12-16. Baseline: tag
`phase18-hw-baseline` (`4723c4b`). Decisions: D-077._

**Status: technically complete on host renders and tests. Not verified
on hardware.** The OPPO A72 was unavailable (owner update) and no physical
device was used. The emulator recordings could not be made (§6). Visual
acceptance is the owner's.

## 1. What changed

| Area (brief §) | Change | Commit |
|---|---|---|
| Baseline | Lifecycle events ignored while the app is deactivated (music fix kept) | `a0c7130` |
| Boosters (§14) | **Confirmed defect fixed:** the tray showed "LV n" unlock badges on every tool during the victory. The session is over, so every tool read as locked. New resting state: dimmed, no badge, "not usable now". Rules and prices unchanged. | `2ba1aaa` |
| Victory (§6–8) | Normal (blue/cyan), Hard (orange/gold) and Super Hard (red/violet) from the level's real difficulty: own ribbon art, persistent HARD / SUPER HARD LEVEL COMPLETE title, rim, rays, lightning arcs, embers, star halos and Ohmi emote (happy, proud, star-struck). Illustrated coin pile on a glow pedestal for the reward. NEXT LEVEL is live from the start; settlement is unchanged and still happens once. | `1ad414d` |
| Failure (§9) | Out of Moves panel: danger tint, power-off title, devices still unpowered always shown ("one to go"), recovery options as secondary buttons, a life row whose spent heart cracks **only after** the life is deducted and saved, "Retry uses 1 life · n of 5 left". Retry is guarded against a double tap. No new purchase prompt. | `4cbb7c4` |
| Living Home (§11) | Turbine rotor turns in its own foreshortened plane (approved art split into tower and rotor); solar glint; indicator lights on the lab, dish, fusion dome and spire; flowing waterfalls with mist; cloud wisps behind and in front of the island. All driven by the scene clock: reduced motion stops them. | `c595671` |
| Journey preview (§11) | "NEXT DEVICE · NAME · LEVEL n": only the name shortens, never the level; larger device art | `6d63fdc` |
| Map (§12) | Checkpoint landmarks (beacon tower lights when complete; star pedestal for a perfect checkpoint), the world's island drifting beside the trace, milestone tiers (checkpoint, gold-rimmed sector finale, world gate that stays stone until reached), an energy haze along completed routes and a breathing halo on the current level. Same data and one-sector lazy loading. | `515e795` |
| HUD (§13) | Audit on 5×5, 6×6 and 7×7, 360 × 740 and 412 × 915, both themes, at the start and with two moves left: no overlap; sources and receivers distinct; channel badges legible. No layout change was needed; the audit is now a test. | `554b162` |
| Ohmi (§10) | Cheers on every celebration card (happy, proud, star-struck by milestone size); points at the Energy Crate and cheers when it opens. Existing: idle hover, blink, glance, point, tap to cheer, win emotes, worried on loss. | `fa338fd`, `f146cc9` |
| Store (§16) | Copy audit: no discount, scarcity or pressure wording. No change. | n/a |

Not done, with reasons:
- **Ohmi on the gameplay screen** (level start, connection): left out on
  purpose (D-077). The board already fills a 360-dp phone, and the brief
  asks for non-intrusive reactions.
- **Audio (§17):** no audio changes this phase. The music lifecycle fix
  is kept. No physical audio or haptic verification was possible.

## 1a. Owner review corrections (2026-12-16)

The owner approved the victory direction and asked for a focused audit.
Findings, each checked against the production code path:

| # | Finding | Verdict | Action |
|---|---|---|---|
| 1 | Cooling Fan unlock showed the flat code-drawn icon | **Test-fixture artifact.** In the app, device art is decoded at launch (`loadArtRasters`) and the reveal draws the illustration. My card render never loaded it. | Card tests now load the production art. |
| 1b | Same root cause, real edge case | **Production defect (narrow).** With reduced motion the card paints once and never repaints, so a celebration opened before the launch-time art finished loading would keep the code icon. | Fixed: the overlay rebuilds when the art arrives and the painters repaint. Regression test fails without the fix. |
| 2 | All 30 collectable device unlocks | All use the illustrated, powered artwork. | New test: every collectable has its production art loaded and its card renders; contact sheet `rewards/devices_contact_sheet.png`. |
| 3 | World unlock relied on a small device icon | Was the same fixture artifact (production showed the island), but the island was the same size as a device. | A world now gets a taller stage, its island fills the ring inside a gold halo with twice the rays, and a gold tag and border. |
| 4 | Sector artwork | | The world's illustrated island stands faintly behind the sector network. The illustrated milestone device is in the new node. |
| 5 | Energy Crate artwork | Production already draws the illustrated crates (`SigEventIcons.crate` → `crateRasters`); my earlier render was a fallback. | Test asserts all four crate illustrations load; render `rewards/crate_opening_light.png`. |
| 6 | "0 of 0 devices powered", four hearts vs "3 of 5 left" | "0 of 0" is the **fixture** (it passed no devices; every level has devices). Four hearts with "3 of 5 left" is **correct** (the hearts are the lives now, the text is after the retry) but read as inconsistent. | Copy now says "3 of 5 left afterwards". The device line is hidden if a level ever had no devices. A full-screen test checks devices, hearts and text against the real state. |
| 7 | Identical moves in the victory screenshots | **Fixture constants**, not production. Production passes the session's real `movesUsed` and `moveBudget`. | Full-screen test plays levels 45, 80 and 95 with real taps and checks moves (16/19, 28/31, 23/25), stars, devices and the prestige title. |
| 8 | Component renders presented as screenshots | Agreed. | The isolated victory and failure images are removed from the evidence. Panels are now captured full screen with the board and HUD behind them; the island-only images moved to `home/components/`. |

No gameplay rule, campaign data, price, reward, lives timer or save
format changed (`git diff phase18-hw-baseline` over levels, economy,
campaign tooling and save is empty).

## 2. Unchanged (verified)

- `git diff phase18-hw-baseline -- assets/levels lib/game/economy
  lib/game/levels/campaign_structure.dart tool/campaign` is empty.
- `dart run tool/generate_campaign.dart --check`: campaign reproducible.
- No new dependencies, permissions, currencies, prices or rewards. Ads
  and purchases stay disabled. The three-minute life regeneration is
  unchanged. Save format unchanged (no migration).

## 3. Tests

- Full suite after the owner-review corrections: **1,153 passed, 0
  failed** (`flutter test -j 2`, 4 min 2 s); before them, 1,139.
  `flutter analyze`: no issues. `dart format`: clean.
- New tests: victory prestige renders (3 × 2 themes), victory tray
  resting state, failure flow (double tap spends one life, crack after
  deduction, panel fits at 360 × 740), living island (rotor maths, both
  themes), next-device line, map renders (two positions × two themes),
  HUD readability (12 cases), celebration Ohmi (7).
- Integration tests were not run on a device this phase (§6).

## 4. Evidence

`build/evidence/phase18_final_refinement/` (gitignored). All images are
**host renders** made by the Flutter test engine from the real widgets,
or frames from earlier real OPPO A72 recordings ("before"). No mock-ups.

| Folder | Contents |
|---|---|
| `screenshots/` | **Full screens from real play** (seeded save, real taps, board and HUD behind): `victory_{45,80,95}_{light,dark}.png` (Normal, Hard, Super Hard), `failure_45_{light,dark}.png` (4 lives) |
| `home/` | `home_level100_{light,dark}.png` (full Home, mid-campaign save); `components/island_*` (island scene alone, two moments) |
| `map/` | `map_{light,dark}_{146,496}.png` |
| `gameplay/` | `hud_{5x5,6x6,7x7}_{360,412}_{light,dark}_{start,lowmoves}.png` (24) |
| `rewards/` | Celebration cards with production art: `celebrate_{device,sector,world}_{light,dark}.png`, `devices/unlock_01…30_*.png`, `devices_contact_sheet.png`, `crate_opening_light.png` (card components, not full screens) |
| `before_after/` | `before_victory_*_dark.png`, `before_home_light.png` (OPPO A72 frames, Phase 18 build), `map_before/` (host render, baseline code) |
| `release/` | release APK and `SHA256SUMS.txt` |

## 5. Release APK

| | |
|---|---|
| File | `release/snap_circuit_phase18_11_7030564_release_DEBUG-KEY-SIGNED_not-for-store.apk` (the earlier `1da16cc` build is in `release/superseded/`) |
| Build | `flutter build apk --release`, existing signing configuration |
| Signing | **Android debug key** (no owner key on this machine; none generated). Not uploadable to a store. |
| Commit | `7030564` (code); docs follow in the next commit |
| Size | 62,804,959 bytes (Phase 18: 62,382,202; +423 KB for the ribbons and turbine split) |
| SHA-256 | `e6a10c30018567561b3cd5b56da5ec563ae0371487331376b3a1dcf482e98ae0` |
| Package | `com.elevateurbox.snapcircuit`, versionName 0.1.0, target SDK 36 |
| Permissions | `INTERNET` (D-067 probe) and the standard dynamic-receiver permission; nothing new |

Install (owner's choice, any test device): `adb install -r <apk>`. It uses
the production id, so on a phone that already has a debug-key build it
updates in place and keeps the save. On a phone with a differently signed
build, Android refuses the update; do **not** uninstall to force it,
because that deletes the save. It was not installed on any device.

## 6. Missing evidence (honest list)

The eight emulator recordings (showcase, victory comparison, failure,
Home and Ohmi, map, rewards, Light gameplay, Dark gameplay) **were not
produced**:

1. The first attempt drew a black screen (the known D-076 emulator fault).
   After a cold boot the Phase 17 APK rendered correctly, so the emulator
   was usable again.
2. The second attempt's profile build ran with the emulator open. Free RAM
   fell to 0.8 GB, and Claude Code stopped the background run for low
   memory before the scene started. Following that instruction it was not
   restarted.

Ready to run when memory allows: `build/art18/emu_scene.sh <scene>
<light|dark>` (emulator, real time, no speed-up) with the scenes `showcase`,
`victory_{normal,hard,super_hard}`, `failure`, `home`, `map`, `crate`,
`device_sector`, `world` and `gameplay` (`--dart-define=MINUTES=2`), added
to `integration_test/phase18_hardware_scenes_test.dart`. Build the profile
APK with the emulator closed first.

The owner-review pass did not retry the emulator: the host had about
6 GB free, and the last attempt was stopped for low memory. All checks in
§1a are host tests and host renders.

Still deferred to hardware: frame timing, memory, and audio and haptic
feel (`PHASE18_PERFORMANCE_REPORT.md` §3.4).
