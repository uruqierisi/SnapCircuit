# Phase 18F — Report: game feel, Living World, OVERCHARGE

Branch `feature/phase-18-premium-quality`, from `37641f6` (Phase 18E) to
the commit named in §X. Spec: `docs/PHASE18F_MASTER_BRIEF.md`. Status of
every requirement: `docs/PHASE18F_REQUIREMENTS_MATRIX.md`; exact counts in
`docs/PHASE18F_FINAL_COMPLIANCE.md`.

Everything was built and checked on the Windows host and the Pixel 10
API 37 emulator (`emulator-5554`). **Nothing ran on the owner's phone**, so
no sound, haptic or frame-rate result in this report is a phone result.

## A. Executive summary

18F makes the moment-to-moment play feel electric and gives the player
short and long goals:

- **Electricity 2.0:** a 150 ms rotation with press and magnetic seat;
  energy that travels the real path, tiered by what a move actually
  powered (small, long, multi-device, completion); a short discharge when
  power is lost.
- **Living devices:** 25–35 % larger, each of the 31 models with its own
  power-up, running and shutdown animation.
- **Victory 2.0:** signature moments (PERFECT, CLUTCH, POWER SURGE,
  OVERCHARGED, …) on a backing plate; no "+0" on paid replays; NEXT works
  as soon as it shows; and the coin counter no longer rolls back.
- **OVERCHARGE win streak:** a five-stage meter from level 6 (Home and
  victory) with save v12 and a tested v11 migration. Booster grants are
  implemented, evaluated and **kept off** pending the owner (F-08).
- **Living World:** the Home island is powered object by object from
  level 1, with each world's landmarks lit per sector. Milestone victories
  show what was switched on and what comes next.
- **Ohmi** stays beside the board and reacts. **Adaptive music** has
  three original layers. Move sounds vary. The first 20 levels are
  restrained: no early meter or trivial PERFECT, and a new-energy preview
  and discovery.
- **Accessibility and performance:** layouts fit at 1.3× text, and reduced
  motion is honoured in the new effects. Living World painting is cheaper.
  Automatic visual quality drops decoration, never feedback, when frames
  run long.

- **Result:** 1,831 host tests pass, with 0 failing and 0 skipped (18E
  baseline: 1,688). `flutter analyze` is clean, the campaign reproduces,
  and every emulator integration run passed. The release and QA APKs were
  built at `51bf40d` (§U, §V).

## B. Original game-feel problems

See `docs/PHASE18F_GAME_FEEL_AUDIT.md` (14 findings ranked by impact on
"one more level"; the coin counter rollback at level 52 was P0).

## C. Implemented (commits in §X)

| Area | What | Doc |
|---|---|---|
| Coin counter | `BalanceHold`: pre-win number until the coins fly, then monotonic | AUDIT #1 |
| Electricity | tiers, travelling front, discharge, rotation feel | ELECTRICITY |
| Devices | size +25–35 %, personalities for 31 models | ELECTRICITY §Devices |
| Victory | moments, accents, plate, no +0, NEXT live at once | AUDIT, F-06, F-09 |
| OVERCHARGE | streak rules, meter on Home and victory, save v12, grants off | OVERCHARGE_ECONOMY |
| Living World | island objects, world landmarks, status line, milestone victories | LIVING_WORLD |
| Ohmi | companion band beside the board, mood machine, discovery reaction | F-12 |
| Audio | 3 music layers, scene mixing, 8 new SFX/variants | AUDIO |
| First session | moments and meter introduced gradually, energy discovery | AUDIT §First 20 |
| HUD / accessibility | 1.3× text fixes, reduced-motion heart | F-15 |
| Performance | island caching, blur-free glows, idle painters stop, quality governor | PERFORMANCE |
| QA | QA launcher APK, release isolation test | QA §6 |
| Reward screens | Journey counter waits for the coins like every other reward screen (F-21) | KNOWN_ISSUES |

## D. Electricity

Detail: `docs/PHASE18F_ELECTRICITY.md`.

- **Rotation:** 190 → 150 ms, with an immediate 7 % press and a 2 %
  magnetic seat. No elastic wobble. Rapid taps always land on the engine
  state.
- **Connection tiers:** from the analysis diff.

  | Tier | When | Feedback |
  |---|---|---|
  | none | nothing new | rotation sound |
  | small | a short run | snap and pulse |
  | long | ≥ 4 tiles or 1 device | a front travelling the real path at 62 ms per tile, `connect_long` |
  | multi | ≥ 2 devices | coordinated wave, `power_surge`, delighted Ohmi |
  | complete | the circuit is solved | `circuit_complete` before the victory |

- **Junctions:** the front leaves a spark at junctions and device
  contacts.
- **Disconnection:** a 0.22 s fade with a few discharge sparks and a soft
  `disconnect`. No shake.
- **Text:** small moves never show text.

## E. Devices

- **Size:** 0.8 × tile (40–72 dp), up from 0.6 (32–54 dp); ≥ 25 %
  larger on every campaign level without clipping.
- **Personality:** 31 models built from 10 part types, each with its own
  power-up, running loop and shutdown (rotors, lamps, screens, arms).
- **Reduced motion** shows the end states.
- Tests: `signature_layout_test`, `sig_device_life_test`.

## F. Victory and the coin counter

- **Coin counter (P0, AUDIT #1):** `BalanceHold` keeps the pre-win number
  until the coins fly, then only counts up. The rollback seen at level 52
  is gone (`balance_presentation_test`).
- **Signature moments:** PERFECT CIRCUIT, CLUTCH, POWER SURGE!,
  OVERCHARGED!, ON FIRE! and others, shown on a backing plate with one
  accent each.
  - PERFECT needs a verified minimum of at least 4 moves (F-14).
  - Hard and Super Hard keep their prestige staging.
- **Replays:** a paid replay shows stars and moves instead of "+0". NEXT
  works as soon as it is visible (F-06, F-09).
- **Speed:** normal wins stay short; nothing waits on a long sequence.
- Tests: `victory_moments_test`, `victory_variant_test`,
  `sig_victory_prestige_test`.

## G. Win streak and OVERCHARGE

- **Streak:** first clears count. A replay is neutral, and a loss or
  abandon resets it.
  - Five stages, ending at OVERCHARGED! on the fifth win.
  - Shown on Home and on the victory from level 6.
  - Signature `streak_step` sound.
- **Save v12** adds `overcharge` (streak, best, grantDay, grantsToday).
  The v11 → v12 migration is tested (`save_migrations_test`) and was run
  in place over the private-reset save on the emulator (QA §7).
- **Booster grants** are implemented and simulated, but **off**
  (`grantsEnabled = false`, F-08). See L.

## H. Living World

Detail: `docs/PHASE18F_LIVING_WORLD.md`.

- **Model:** pure, derived from the levels cleared in the current world,
  so no save change.
- **Home island:** milestones at 1, 3, 5, 10, 15, 20, 30, 50, 75 and 100
  light the emblem, lamps, reactor, district traces, rim, beacon, pads
  and waterfalls.
- **World island:** five authored landmark spots in each of the 20
  worlds light at sectors 2–5 (levels 200–500).
- **Home status line:** the next objective, exact, e.g. `REACTOR ONLINE ·
  5 LEVELS TO DISTRICT ONLINE`.
- **Victory:** a milestone victory shows the object, its title and what
  comes next.
- **Coverage:** every world gets the milestones and its own landmarks.
  The island artwork itself is shared by all worlds (KNOWN_ISSUES).

## I. Ohmi

- Ohmi stays beside the board in the free band, only where a whole Ohmi
  fits, and never over the board.
- **Moods** (pure `OhmiState`), no text bubbles:
  - thinking after 8 s still
  - pleased on a long connection
  - delighted on several devices
  - worried when moves run low (looking at the counter)
  - surprised on a last-move win
  - energized at OVERCHARGE stage 3 and up
  - wide-eyed on a new energy
- **Cost:** Ohmi is rebuilt only when the look changes (perf commit
  7e4e791). Victory staging is unchanged from 18B (KNOWN_ISSUES).

## J. Sound and music

Detail: `docs/PHASE18F_AUDIO.md`.

- **Adaptive music:** the Lab Loop plus three original layers (home,
  tension, pulse).
  - Loops are 45.714 s long and stay in step.
  - Changes are 0.9 s crossfades; the music never restarts between
    levels.
  - Measured mixes sit within about 2 dB of each other.
- **Variation:** tap, rotate and snap have three timbral versions at
  identical RMS, played in a fixed rotation. No random pitch.
- **New cues:** `connect_long`, `power_surge`, `circuit_complete`,
  `disconnect`, `junction`, `streak_step`, `world_light`.
- Phone speakers were not tested.

## K. First session

AUDIT §First 20:

- **Pacing:** level 1 lights a lamp within seconds. Living World
  milestones arrive at 1, 3 and 5. Moments are restrained (no PERFECT
  below a 4-move minimum), and the OVERCHARGE meter is introduced at
  level 6.
- **Variety in levels 1–20:** new devices on 1, 3, 5 and 6; two-device
  boards from 8; 4×4 from 11; boosters unlock on 3, 5, 8, 12 and 15;
  locked tiles from 16.
- **New energy:** level 20 previews PLASMA GREEN and level 21 discovers
  it. The greeting plays once, not on every retry; fixed in 0a61095.

## L. Economy

Detail: `docs/PHASE18F_OVERCHARGE_ECONOMY.md`. The simulation is
200 seeded runs per archetype over 30 days.

| | Proposal A (Free Turn at 3, Hint at 5, 2 a day) | Proposal B (Hint at 5, 1 a day) |
|---|---|---|
| Boosters added in 30 days | 29–59 | 10–27 |
| Value vs coins earned | 12–17 % | 7–9 % |
| Farming | none (replays neutral, one cap) | none |

- Today a player gets about 12 boosters a month from daily rewards and
  2–7 from Journey Rewards, so A would multiply the free supply 2–4×.
- **Decision (F-08):** grants stay off. Owner choice: B (recommended),
  A, or neither.
- No other economy value changed: prices, level rewards, Journey, daily
  rewards, spin and events are untouched.

## M. Fresh player versus private-reset player

`docs/PHASE18F_QA.md` §5 and §7.

- **Paid levels:** a reset player sees the presentation moments again
  (Living World, discovery, streak) but cannot earn twice. Only stars
  never paid before are paid. This was verified live on the emulator
  over the 18E reset save (levels 1, 2 and 4 paid only their missing
  stars; level 3 paid nothing).
- **Journey claims** stay claimed.
- **Events:** an old level never counts as new.

## N. Tests

`docs/PHASE18F_QA.md` §1–§3.

- **Host:** 1,831 passed, 0 failed, 0 skipped at `51bf40d`. That is
  143 more than the 18E baseline of 1,688. No test was weakened; QA §2
  lists the three tests changed on purpose.
- **Gates:** `dart format` passes (0 of 708 files changed), `flutter
  analyze` reports no issues, and `generate_campaign --check` reports
  "Reproducible".
- **Emulator integration** (`emulator-5554` only), all "All tests passed"
  with 0 error lines:

  | Set | Runs passed |
  |---|---|
  | `after_final` | 11/11 |
  | `before` (18E build) | 11/11 |
  | `showcase_final` | 5/5 |
  | `fresh_player_final` | 1/1 |
  | Controlled A/B | 12/12 |

- **Independent review:** a separate code-review agent covered the economy,
  save, progression and QA diff. Verdict APPROVE: no CRITICAL, HIGH or
  MEDIUM finding, and three LOW notes (KNOWN_ISSUES).

## O. Emulator performance

`docs/PHASE18F_PERFORMANCE.md`. Controlled A/B on the emulator, before
(37641f6) against final, in ms:

| Scene | Median frame | Slowest 10 % of frames |
|---|---|---|
| Home | 45.1 → 39.6 | 75.4 → 84.2 |
| Rotation | 44.6 → 45.1 | 77.4 → 93.2 |
| Three networks | 39.0 → 53.4 | 78.3 → 115.9 |

- Medians are about level. The slowest frames cost more because the new
  feedback (travelling fronts, device power-up, waves) is never removed by
  the quality governor (KNOWN_ISSUES).
- **No phone frame rate is claimed.**

## P. Limitations and unfinished work

`docs/PHASE18F_KNOWN_ISSUES.md`. The main ones:

- **Nothing was tested on a phone:** feel, frame rate, sound and haptics.
- **Recordings:** they do not reach a real 30 fps (at most 19 distinct
  frames a second on the emulator; REC-006 BLOCKED).
- **OVERCHARGE grants:** off until the owner chooses (F-08).
- **Ohmi:** in the victory, Ohmi keeps the 18B peek staging. Only four
  approved poses exist.
- **Peak frame cost:** higher on multi-network moves.
- **Energy Crates:** not opened live.

## Q. Before/after evidence

All paths are under `build/evidence/phase18f/`.

- **Clips:** `before/` (18E) and `after_final/` (18F) hold the same eleven
  scenes, levels and taps.
- **Contact sheets:** `contact_sheets/baf_*.png`, one per scene.
- **Coin counter:** `contact_sheets/coin_counter_before_after.png`. At 10
  frames a second, 18E rolls back 1580 → 1540, while 18F holds 1500 and
  then only counts up.
- **Journey counter:** `contact_sheets/journey_counter_after_fix.png`.
- **Showcase:** its first four segments are before/after pairs.

## R. Continuous gameplay recording

`build/evidence/phase18f/fresh_player_final/video/fresh_session_dark.mp4`
is 785.3 s of continuous real-time play:

- It starts from an empty isolated save and goes from level 1 to 18.
- It includes a loss and a retry.
- Inputs are legal, automated taps.
- The timeline is in `MANIFEST.md`.

## S. Showcase recording

`build/evidence/phase18f/showcase/SnapCircuit_18F_showcase.mp4` runs
232.8 s at 570×1280, 30 fps container, with the original game audio.

- **Listening copy:** `SnapCircuit_18F_showcase_listening_copy.mp4`,
  normalized to −16 LUFS.
- **Audio:** WAV files of both are in `audio/`.
- **Labels:** every frame reads "Phase 18F - Android emulator, QA build -
  real time".
- **Checks:** no black frames. The still stretches are held result screens.
- **Timeline:** in `MANIFEST.md`.

## T. Review ZIP

`build/evidence/phase18f/SnapCircuit_18F_Review.zip`. Its contents are
listed in `ZIP_CONTENTS.txt` inside it.

## U. Release APK

`build/evidence/phase18f/final/snap_circuit_phase18f_51bf40d_release.apk`

| | |
|---|---|
| SHA-256 | `837236ddfc39e03ee32016d1c37b6c68b87f811c156acddf2a898e08e1620db0` |
| Package | `com.elevateurbox.snapcircuit` |
| Version | 0.1.2, code 3 |
| Label | "Snap Circuit" (the owner's working-tree label) |

- **Signing:** the same certificate as the installed b03d404 release
  (`afe24c4c…ff66c008f`).
- **Permissions:** unchanged.
- **Difference from the eeb5e56 release:** only `libapp.so`.
- **Clean:** no maintenance, QA or development-ad strings.

## V. QA APK

`build/evidence/phase18f/final/snap_circuit_phase18f_51bf40d_QA_profile_isolated.apk`

| | |
|---|---|
| SHA-256 | `bd8bc4967fab2929255220b96bb344ee87965f42a8cd34ced8c1617e6df41866` |
| Package | `com.elevateurbox.snapcircuit.test`, installs beside the real app |
| Build | profile |
| Label | "SNAP CIRCUIT TEST" |

The banner reads "QA", and the ads are simulated, labelled "NOT REAL ADS".

## W. Install commands (PowerShell 5.1, printed only, not run)

See `docs/PHASE18F_DEVICE_CHECKLIST.md`. The release installs over the
current app in place and keeps its save. The QA APK is a separate app.

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
$dir = "C:\Users\codex\Desktop\ElevateUrBox\SnapCircuit\build\evidence\phase18f\final"
& $adb -s 97dc1f89 install -r "$dir\snap_circuit_phase18f_51bf40d_release.apk"
& $adb -s 97dc1f89 install -r "$dir\snap_circuit_phase18f_51bf40d_QA_profile_isolated.apk"
& $adb -s 97dc1f89 shell dumpsys package com.elevateurbox.snapcircuit | Select-String versionCode
```

Do not uninstall first. `install -r` keeps the save, and uninstalling
deletes it.

## X. Local commits

There are 39, including the documentation commit, commits since `37641f6`, all on
`feature/phase-18-premium-quality`. They are not pushed or merged.
`git log --oneline 37641f6..HEAD` lists them, ending with:

- `ee948a6`: test(qa): CLUTCH showcase scene
- `51bf40d`: fix: Journey counter waits for the collected coins
- the documentation commit for this report

## Y. What the owner should test on the phone

`docs/PHASE18F_DEVICE_CHECKLIST.md`:

- install-over upgrade and the save
- rotation feel and haptics
- frame rate on multi-device moves, and whether the quality governor
  keeps full decoration
- sound on the phone speaker and headphones, and the music balance
- Ohmi and device sizes on the real screen
- the OVERCHARGE meter and the streak over a real session
- the Journey counter

## Z. Readiness for Phase 19

**Ready, with conditions.** On the computer every 18F system is built,
tested and verified on the emulator. Three things are open:

1. **Owner decision:** OVERCHARGE grants, B, A or none (F-08).
2. **Phone checks:** the checklist in Y. The emulator cannot judge feel,
   sound or frame rate, and peak frame cost rose on busy moves.
3. **Art and recording:** more Ohmi poses and real 30 fps capture need
   either approved new art or the phone.

Phase 19 was not started.

### Status by kind

- **Implemented and tested** (host tests plus emulator): everything in C.
- **Implemented but not physically tested:** everything. No phone was
  used.
- **QA-only:**
  - the QA launcher and its presets
  - simulated POWER CHARGE videos
  - seeded streak and Living World states
- **Proposed:**
  - OVERCHARGE booster grants (A/B)
  - a full-body victory Ohmi staging
  - capping simultaneous device power-ups if the phone stutters
- **Blocked:**
  - real ad network (not allowed this phase)
  - real 30/60 fps capture and physical validation (the phone is off
    limits this phase)


## Player self-review (brief §26)

Answered from the emulator footage and screenshots of the final build,
not from the code. "Emulator" means the Pixel 10 API 37 image, which
renders at about 20–25 fps and is captured at no more than 19 distinct
frames a second. The answers about smoothness are therefore judgements of
intent and timing, not of phone smoothness.

| Question | Answer | Evidence |
|---|---|---|
| Does rotating a tile feel satisfying? | Yes, within what the emulator shows. The turn is quicker (150 ms), the press reads at once and the tile seats instead of wobbling. Rapid taps never lose a turn. The click varies over three versions, so ten turns in a row do not sound identical. | `cmp_rotation` before/after |
| Can I see electricity travel through the actual circuit? | Yes, on long connections: the front walks the solved path tile by tile and sparks at junctions. Short moves only pulse, by design, so the board is not noisy. | `cmp_multi`, `cmp_networks` |
| Are the devices large enough to recognise? | Yes: about a third larger, and lamps, fans and robots read at a glance on 3×3–5×5 boards. On 8×8 boards they are still small (the tile is small). | level 4/5 screenshots, `cmp_networks` |
| Do devices feel alive? | Mostly. Fans spin up and coast down, lamps warm and cool, screens boot. Idle loops are subtle; on the emulator they are often off because the quality governor runs `reduced`. | `cmp_multi`, `sc_discovery` |
| Is activating multiple devices memorable? | Yes, it is the strongest moment after the victory: a coordinated wave, the surge sound and a delighted Ohmi. POWER SURGE! as a title needs three devices. | `cmp_networks` |
| Is the final connection emotionally satisfying? | Yes: the completion cue lands before the victory panel, and the panel's stars and moment follow without a dead pause. | `cmp_first`, upgrade `26`/`30` |
| Does a difficult victory feel more meaningful? | Yes: Hard and Super Hard keep their prestige staging, add CLUTCH when won on the last move, and bring the tension layer during play. | `cmp_prestige` |
| Are normal victories fast enough? | Yes: NEXT works the moment it shows, and paid replays skip the coin flight. | upgrade `26` |
| Does the world visibly react to my progress? | Yes, early: level 1 lights the emblem, 3 the plaza lamps, 5 the reactor, and Home says what comes next. Later the steps are spaced (30, 50, 75, 100, then one per sector), so mid-sector there is a stretch with no new object. | `sc_world`, `cmp_home_*` |
| Do I understand what I am working toward? | Yes: the Home status line names the next object and its distance in levels, and Journey shows the next reward and device. | upgrade `21`, `27` |
| Does the first session become interesting quickly? | Yes: within five levels the player has lit three island objects and met three devices, PERFECT is possible from level 4 and the streak meter appears at 6. Levels 1–20 are still one energy colour per board; the 20/21 preview and discovery make the change an event. | `fresh_session` |
| Does Ohmi feel like a companion? | Partly. Ohmi reacts to meaningful moments beside the board and never covers it. Only four approved poses exist, and in the victory Ohmi still peeks from behind the panel (KNOWN_ISSUES). | `sc_discovery`, `cmp_failure` |
| Is the sound pleasant after repeated play? | On the emulator mix, yes: variants rotate, there is no random pitch, and the music layers change by crossfade within about 2 dB. Not verified on phone speakers. | AUDIO §4 |
| Is the board still immediately readable? | Yes: no text on small moves, decoration drops before feedback when frames run long, and Ohmi and devices stay clear of tiles. | all clips |
| Does the game feel visually consistent? | Yes. Play, victory and the reward screens (Journey, Spin, POWER CHARGE, Store, milestone scenes) share item art, the reveal with Ohmi, COLLECT and a counter that moves only when the coins land. The one exception, Journey, was fixed (F-21). Energy Crates were not opened live. | `screenshots/rewards/` |
| Do I want to play another level? | Yes: the streak, the next Living World object and the next device give three short goals at every victory. | — |

Refinements made because of this review: the new-energy greeting no
longer repeats on a retry (0a61095), and Ohmi is no longer rebuilt every
frame (7e4e791). The Journey counter now waits for the collected coins
(51bf40d). The two "partly" answers have open art requirements in
KNOWN_ISSUES; they are not fixable without new approved art.
