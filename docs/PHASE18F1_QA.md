# Phase 18F.1 — QA results

Everything here ran on the Pixel 10 API 37 emulator (`emulator-5554`)
or in host tests. **Nothing was run on the owner's phone.** QA scenes use
the isolated test app `com.elevateurbox.snapcircuit.test` and their own
profile. They never touch a real save.

Scenes: `integration_test/phase18f1_session_test.dart` and
`phase18f1_crate_scene.dart`. They are run by
`build/phase18f1/tools/emu_scene_18f1.sh <scene> <theme>`.

Each check prints `QA PASS|FAIL|NOTE id: detail`. A failed check fails the
test at the end of its scene. Logs are in
`build/evidence/phase18f1/session/logs/`.

> **Letterboxed first runs.** The first runs of the scene file did not
> initialise `IntegrationTestWidgetsFlutterBinding`, so the app drew in
> an 800 × 600 test surface in the middle of the screen. The crate logic
> checks of those runs are valid, because the claim path does not depend
> on the surface size. Their videos are not valid evidence and were moved
> to `session/letterboxed_runs/`. In `first_a` and `first_b`, PLAY was
> hidden under the tab bar, so those scenes stalled. Every scene was
> rerun on the integration binding (commit "18F.1 scenes run on the
> integration binding").

## 1. Energy Crate (§16)

The only shortcut is the seed: POWER REACTOR progress of 20 stars this
week, which reaches two milestones. The claim itself runs the production
path:

Home → EVENTS → crate card → OPEN CRATE → `PlayerEvents.openCrate` →
atomic save → cinematic → COLLECT.

| Check | Dark | Light |
|---|---|---|
| Eligible: "Energy crate at 20, ready to open" | PASS | PASS |
| OPEN CRATE tapped three times in 120 ms | paid once | paid once |
| HOME pressed during the reveal, back after 4 s | COLLECT shown; +40 coins, +1 Hint, claimed {1} | same |
| Card shows *opened* after COLLECT | PASS | PASS |
| HOME on Home after the claim, back | still +40 / +1, claimed | same |
| In-process relaunch from the save file | still +40 / +1, claimed; card *opened* | same |
| Cold restart (host force-stop, new process, `crate_restart`) | claimed {1}; coins 940 = 900 + 40; Hint 1; card *opened* | — |

**Defect found and fixed (G-20).** The save is fast, so the cinematic
appears within one tap interval. The second and third taps of a quick
multi-tap skipped the reveal and then collected the crate. The player
never saw the contents, although the payment was correct.

Crate and reward reveals now ignore taps for 450 ms after they appear and
after a skip. This is covered by:
- `sig_crate_sheet_test`: "the double tap that opened a crate neither
  skips nor collects";
- `sig_reward_reveal_test`: "taps in the first moments do not skip the
  reveal".

**Not separately re-verified in 18F.1:** Power Spin, the Store purchase
flows, simulated POWER CHARGE, Discovery Lab and the Sector, World and
Campaign Complete celebrations. Their 18F results and host tests are
unchanged, and none of their code changed in 18F.1 apart from the shared
reveal tap guard.

## 2. Responsive layouts (§17)

`test/features/gameplay/responsive_matrix_test.dart` has 84 cases, all
passing. It drives the real app on real campaign levels:
- 1 (3 × 3);
- 190 (7 × 7 with six devices, the densest board);
- 420;
- 10000 (the last level).

It covers six phones (320 × 568, 360 × 640, 360 × 740, 390 × 844,
412 × 915, 412 × 1000), text scale 1.0 and 1.3, both themes, a 32 dp
status bar and a 24 dp gesture inset. Each case asserts:
- the rendered level id;
- that nothing overflows;
- that the board, HUD and booster toolbar are on screen.

Victory (NEXT LEVEL, or DONE on level 10000) and Out of Moves (RETRY) are
covered on the densest and the last levels, and Home and Store on level
10000. Renders: `build/evidence/phase18f1/host/responsive/` (96 PNG).

Defects found and fixed:

| Defect | Fix |
|---|---|
| Host tests could not open levels past 100 (only the v1 file was parsed), so 18F's "large text" test used level 100 | Disk asset bundle and `CampaignLoader(isolate:)` seam (G-23); the matrix asserts `c190`, `c420`, `c10000` |
| Home overflowed by up to 51 px on 568 dp with system bars, and on 640 dp with 1.3 text and a 48 dp navigation bar; PLAY was pushed off screen | Home compacts on the height left after insets (G-21) |
| Out of Moves overflowed by 27 px at 1.3 on high levels (3 px even at 412 dp); the device count was truncated at 320 dp | Text capped at 1.15 in the panel; two status lines stay on one line (G-22) |

Not covered per size: reduced motion, sound off, music off and haptics
off. Existing tests cover them; they do not change layout.

## 3. First session: fresh and private-reset players (§15)

Run on the emulator. The scene is `integration_test/phase18f1_session_test.dart`, and the
logs are in `session/logs/first_{a,b}_*.drive.log`. Every move is a legal tap from the
level's own solution, and every popup between a win and the next board is
logged and dismissed the way a player would.

### Profile A: brand-new player, levels 1–20 (light theme)

**Result:** 5 of 5 checks PASS (`first_a_light.drive.log`, 10 min 26 s).

**Times**
- **Boot:** Home 5.97 s after launch; first board 4.49 s after PLAY.
- **NEXT LEVEL → next board:** 2.46–3.07 s on every level, median about 2.6 s.
  This includes any celebration.

**Option B**
- The fifth consecutive win (level 5) granted **+1 Hint**.
- The second qualifying streak the same day (level 11) granted **+0**. This
  matches the one-per-local-day cap.

**Honest loss on level 7:** every move was spent on a tile the solution never
turns. Out of Moves appeared, then RETRY. Lives went **5 → 4**, and the
streak reset (it restarted from 0 at the next win).

**Popups between a win and NEXT LEVEL:**

| Level | Popups | What they are |
|---|---|---|
| 6 | 1 | milestone celebration |
| 10 | 2 | two milestone celebrations in a row |
| 19 | 1 | milestone celebration |
| 20 | 2 | milestone celebrations |
| all other levels | 0 | — |

No level stacked more than two dismissals. Every popup had a single
CONTINUE action. Nothing appeared during play.

### Profile B: representative private-reset player (dark theme)

The player is built with the production `CampaignReset.apply`, starting
from a level-31 player:
- 1–3 stars on every level;
- 2400 coins and every booster;
- Power Reactor progress.

The reset player then replays levels 1–6.

**Result:** 5 of 5 checks PASS (`first_b_dark.drive.log`, 3 min 07 s).

**Reset preserves:** coins, boosters, lives, the event and paid-star history
are all unchanged. The list of violations is empty.

**Replays pay only stars never paid before:**

| Stars paid before the reset | Paid on replay (3 stars) |
|---|---|
| 1 | +20 |
| 2 | +10 |
| 3 | +0 |

A level already paid in full shows "STARS 3 / 3", not "+0".

**No Overcharge Hint** on any replay. Grants need a reward baseline of 0, so
reset players never farm them.

**Journey claims:** unchanged by the replays; the JSON is compared before and
after.

**NEXT LEVEL → next board:** 2.8–3.7 s.

**Earlier runs, kept for the record.** The first first_a run, at
`session/degraded_runs/`, ran 20 minutes on an emulator whose host-GPU
path degraded from 06:45 into the recording:
- 650 s of black frames; the validator returns FAIL;
- NEXT → board rose from 3 s to 5–7 s.

That run also exposed two scene bugs:
- The retry check read the lives before the save landed: the old board is
  still mounted under the panel.
- The grant check ignored the daily cap.

Both were fixed in the scene, and the production code is unchanged. The
rerun above used a cold-booted emulator.

## 4. Session recordings (validator)

The scene runs were recorded with scrcpy on a cold-booted emulator (the
§5 workflow). Each recording was then checked with `tool/qa/validate_recording.py`:

| Recording | Verdict | Why |
|---|---|---|
| `session/video/first_a_light.mp4` | REVIEW | Only still stretches of up to 8.5 s: the scene's pauses between levels. No black or corrupted frames. |
| `session/video/first_b_dark.mp4` | REVIEW | Still stretches only. |
| `session/video/crate_dark.mp4` | REVIEW | Still stretches only. |
| `session/video/crate_light.mp4` | **FAIL** | Audio is 4.8 s longer than video, across the HOME/back cycles. The picture has no black or corrupted frames. |
| `session/video/stability_dark.mp4` | **FAIL** | Black from 00:39: the capture path broke on that boot (see PERFORMANCE §2). |

These are working evidence. The §21 deliverable videos are separate,
recorded and validated on their own.

## 5. Independent review passes (§22)

Each pass was run by a separate reviewer agent. The reviewers worked
read-only and were given the code or the footage, not our conclusions.
Findings were checked against the evidence before acting on them.

### Pass 1: technical review of the 18F.1 diff

| Finding | Severity | Outcome |
|---|---|---|
| Save-recovery SnackBar stayed until dismissed (an action made it persist) | MEDIUM | Fixed `1a45667` (G-30) |
| Reward-reveal tap guard used frame timestamps, so with reduced motion Back could not collect | MEDIUM | Fixed `49cfa52` (G-29) |
| A clock set back to an earlier day reset the Option B daily cap | LOW | Fixed `0151f19` (G-31) |
| The victory band was reserved even when nothing drew | LOW | Fixed `79cd5eb` (G-32) |
| `settleAttempt` ignores a `PlayerRejected` outcome | LOW | No reachable path; documented as K1-13 |

**Reported clean:**
- grants and payments;
- the private reset;
- the v11/v12 upgrade;
- the retry snapshot;
- async work and disposal;
- the rules modules.

### Pass 2: visual and audio review of the runtime footage

**Claims confirmed:**
- retry counter;
- Overcharge Option B;
- Energy Crate;
- Living World progression;
- Light/Dark legibility;
- Ohmi whole on victory.

**Audio (ebur128, measured, not listened):**
- 18F.1 victory: true peak −3.6 dBTP, −22.9 LUFS. 18F: −1.2 dBTP, −21.5 LUFS.
- No clipping and no dropouts.

| Finding | Severity | Outcome |
|---|---|---|
| The Overcharge meter row showed over the bottom tile row for 2–3 frames before the board lifted | MEDIUM | Fixed `32fe484` (G-33). APKs rebuilt and upgrade repeated. |
| Gameplay Ohmi absent on level 19 | MEDIUM | By design: the band under a full-width board is under 52 dp (G-34) |
| Transient win callouts (CIRCUIT COMPLETE, POWER REACTOR) pass over the board for ~1.5 s; about four labels in 2 s | MEDIUM | K1-14, owner sequencing review |
| Crate cross-fade ghost frame, faint level-1 pad outlines in Light, New Device cross-fade, "NEXT · CHARGING STATION" wording | LOW | K1-15 |

### Pass 3: player experience, fresh (5fa1f02 continuous take) and reset (Profile B)

**Works well:**
- about 3 s to the first interaction;
- no popup wall at launch;
- one mechanic per level, introduced in order;
- a fair, clear loss with honest lives text;
- the device reveal cards.

**Interruptions in 13 minutes:**
- six full-screen cards, in four clusters (after levels 7, 10, 19 and 20);
- a victory sheet on every win.

No code was changed from pass 3. Each finding touches core-gameplay,
economy or onboarding design, which the GDD (§48) reserves for the owner.
They go to the owner as review items:

| Finding (reviewer severity) | Our check |
|---|---|
| (HIGH) Event-complete crate cards ("Every crate reached. Open them in Power Events") interrupt the win and name a screen the new player has not seen | Partly confirmed. The victory screen shows first, and the card follows about 3 s later, before NEXT (fresh take 3:23–3:31). The sequencing is the same as in 18F. |
| (HIGH) Home shows several progress systems at once: checkpoint bar, Journey, Overcharge dots, stars. The checkpoint dial's nodes 1–10 read like level numbers | Confirmed visually |
| (HIGH) Journey "1/2 REWARDS READY" piles up with no claim call to action on Home | Confirmed visually; claim lives on the Journey screen |
| (MEDIUM) Every level from 1 to 22 ends on 3 stars; move budgets are generous | Confirmed in the take. This is a balance question (campaign spec). |
| (MEDIUM) Unexplained jargon on result banners (OVERCHARGE stages, "streak Hint already collected", new energy) | Confirmed |
| (MEDIUM) Reset-player replays pay +10 / +20 / "STARS 3 / 3" with no explanation | The payouts are correct (unpaid-star difference, G-09/G-10); the explanation is missing |
| (MEDIUM) Booster "NEW" strips are small; locked slots show from level 1 | Confirmed |
| (LOW) First Home is busy with red badges; Living World plots stay empty to level 22; UNDO · FREE offered on the loss sheet | Confirmed (K1-06 covers the world steps) |
