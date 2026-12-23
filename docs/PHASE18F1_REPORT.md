# Phase 18F.1 — Report

Final gameplay polish, quality control and release candidate. Branch
`feature/phase-18-premium-quality`, from `838d48c` (Phase 18F) to the
commits listed in §Y. Brief: `PHASE18F1_MASTER_BRIEF.md` (unmodified).
Every runtime result below comes from the Android emulator
(`emulator-5554`, Pixel 10 API 37) or from host tests. Nothing ran on the
owner's phone, and nothing here is owner acceptance.

## A. Summary

Phase 18F.1 fixed the defects the owner found in 18F:
- the retry life counter;
- the victory hierarchy;
- Ohmi's placement;
- the corrupted recordings and the claims made about them.

It also shipped Overcharge **Option B**, sound 2.1, a stronger energy wave, a
visible level-1 Living World step, and small-screen fixes. Three review
passes, a reconciliation of every requirement against evidence, and the
release checks added these fixes:
- a release-build leak (the simulated-ad notice);
- a silent new player after an unreadable save;
- five review findings.

Release candidate: `snap_circuit_phase18f1_32fe484_release.apk`. It upgrades
in place over the b03d404 (v11 private-reset save) and 51bf40d (v12) releases
on the emulator.

**Not done or not verifiable here:**
- new character poses or world illustrations (only handoffs);
- device size and activation-motion work (§12, DEV-001/002);
- anything measured on a phone.

## B. Phase 18F claims that were wrong

| 18F claim | Reality | Where |
|---|---|---|
| 18F-REC-002/007: the fresh-player recording was valid evidence | 659 s of its 785 s are black, plus 61 s of noise; the validator says FAIL | RECORDING_VALIDATION §1 |
| All other 18F recordings were fine | 4 more FAIL (`cmp_home_11_dark`, `cmp_prestige_dark`, `cmp_rotation_dark`, `sc_discovery_dark`); 51 REVIEW; 1 PASS | KNOWN_ISSUES K1-01 |
| The release build contained no QA or simulated-ad text | `libapp.so` of the 51bf40d release contained "QA BUILD · SIMULATED VIDEOS · NOT REAL ADS" (unreachable, but compiled in) | fixed `0cf6eb2`, UPGRADE_VERIFICATION |
| Retry showed the lives correctly | It showed "5 of 5 left afterwards" and six hearts for a moment | §E |

The 18F documents themselves are unchanged
(`git diff 838d48c -- docs/PHASE18F_*` is empty). Corrections live in the
18F.1 matrix and this report.

## C. The corrupted recording

**Diagnosis.** Three capture paths were recorded at once:
- scrcpy;
- the emulator's own screenrecord;
- the guest's screencap.

All three broke together, while the app kept rendering normally (frame
timings, logcat, uninterrupted audio). The cause is the emulator's host-GPU
path (gfxstream on the Intel UHD driver) degrading after 1–11 minutes. It is
not the game and not the encoder. The software renderer is clean, but runs
at only 1–5 fps.

**Workflow.**
- Cold-boot before each take.
- Use GLES (`-feature -Vulkan`).
- Record with scrcpy at a maximum of 1280 px.
- Validate every take.
- Retake any FAIL.

The failure still happens: one 18F.1 take broke after 39 s and one after 62 s
(K1-09). Details are in `PHASE18F1_RECORDING_VALIDATION.md`.

## D. Validator

`tool/qa/validate_recording.py`, with 10 self-tests, checks:
- decoding;
- duration;
- audio/video length;
- black, noise and partial frames;
- freezes;
- timestamp gaps and DTS;
- a contact sheet;
- checkpoints at 00:05 … 12:00 and the last 10 s.

**Verdicts:**
- PASS;
- REVIEW, which needs a look by eye; the validator can miss smeared
  corruption (K1-03);
- FAIL.

## E. Retry life counter

**Cause.** During the heart crack, the panel and the HUD added +1 to a count
that was not yet saved. For a moment this showed "5 of 5 left afterwards"
and six hearts.

**Fix (G-04, G-05).** The panel and the HUD read a `RetryLifeDisplay`
snapshot taken when RETRY is tapped. The panel shows 5 → "4 of 5" for the
whole crack. The HUD switches 5 → 4 once the crack ends.

**Evidence.**
- Same seed, every captured frame (`clips/compare/retry_panel_frames_*`):
  - **18F:** two frames with six hearts and "5 of 5";
  - **18F.1:** "4 of 5" with five hearts in every frame.
- Test: `retry_life_counter_test`.
- Fresh session: lives 5 → 4 after an honest loss.

**Open:**
- the purchased-continuation and regen-boundary cases (LIFE-006/007);
- K1-13 (low risk, unreached).

## F. Counter audit

`PHASE18F1_COUNTER_AUDIT.md` covers every counter and reward presentation.
Only the retry counter used an offset; it is fixed.

The other counters hold the value before a settlement until its presentation
lands, and they never move backwards:
- victory coins;
- Power Spin;
- Journey;
- Store;
- crate;
- the Overcharge Hint.

**Evidence:**
- tests: skip, replay, reduced motion, NEXT twice;
- the live crate run: duplicate taps, HOME during the reveal, relaunch and
  cold restart all pay once;
- upgrade B: the Journey claim pays once, also across a relaunch.

## G. Victory 2.1

**Changes:**
- One headline moment, in priority order: OVERCHARGED > CLUTCH > PERFECT >
  POWER SURGE > BRILLIANT > ON FIRE > CLEAN (G-06).
- Secondary moments appear as small discs (G-07).
- A 104 dp band is reserved only when something draws (G-08, G-32), so the
  board lifts and no tile or device is covered.
- Honest grant copy (G-11).
- Replays show "STARS 3 / 3", not "+0".
- The meter row fades in with the headline, never ahead of the board lift
  (G-33, review pass 2).

**Evidence:**
- the before/after level 52 clip: in 18F the PERFECT plate covers the
  board's last row; in 18F.1 the board is clear;
- `victory_moments_test`;
- `sig_result_screens_test`.

**Unchanged:**
- pacing, apart from the victory sting moving after the last star;
- the difficulty variations from 18F (VIC-005/006 PARTIAL).

## H. Electricity and devices

**Done:**
- The energy wave survives reduced quality and runs white-hot (G-16).
- Junction sound softened (§13).

**Not done in 18F.1, unchanged since 18F:**
- device sizes (DEV-001);
- function-specific activation motion (DEV-002);
- the visual multi-device signature;
- junction and arrival visuals (ELEC-002/003 PARTIAL).

## I. Ohmi

**Victory (G-12):**
- the whole figure beside the stars from 390 dp;
- a framed portrait on smaller screens;
- never cut off by the panel.

**Gameplay (G-13):**
- Ohmi takes the free spot farthest from the bottom-edge devices.

**New emote (G-14):**
- *relieved* after a CLUTCH win, drawn on the approved poses. There is no
  new body art.

**Handoff:**
- `design-references/phase18f1/ohmi/`;
- the art ZIP.

**Not done:**
- new poses;
- Ohmi taking an interest in world objects on Home (OHM-004 PARTIAL).

## J. Living World

**Changes:**
- Level 1 lights the plaza rim around Ohmi (G-17). In 18F the first reward
  was hidden under him.
- Unbuilt pads show a dashed planned outline (G-18), drawn on the static
  layer (G-27).

**Renders:**
- levels 0, 1, 5, 30, 50 and 100 in `design-references/phase18f1/worlds/runtime/`;
- emulator clips of Home at levels 1, 2, 11, 31 and 101.

**Known weak spot:**
- the level-10 step (K1-06).

**Worlds:**
- No world art was generated; there is no reference-conditioned generator,
  and upscaling is forbidden.
- The handoff specifies 1536 px masters and 768 px WebP with light layers
  (G-19).
- The 20 world illustrations are the approved 18F art; none is new.

## K. Overcharge Option B

**Rule (G-09, G-10):**
- one Hint for the fifth consecutive first-clear win;
- at most one per local calendar day;
- a clock set back cannot pay again (G-31);
- never on a level whose stars were paid before a private reset;
- saved in the same write as the win.

**Not included:**
- Option A;
- Free Turn;
- a new currency;
- paid protection;
- ads.

**Economy (30 days, 200 runs per archetype):**
- 10–27 Hints per player;
- a hard ceiling of 30;
- 7–9 % of coin value;
- replay farmers get 0 (`PHASE18F1_OVERCHARGE_ECONOMY.md`).

**Emulator:**
- the fresh session got +1 at level 5;
- the second streak the same day got +0;
- the reset profile got no grant on replays;
- the level 30 clip shows "+1 HINT · 1 owned".

## L. Audio

**Sound 2.1 (G-15):**
- Tap, rotate and snap (three variants each) and junction were regenerated.
  They are about 2 dB softer on a phone speaker, without the fizz.
- The victory sting comes after the last star.
- Layer trims give the victory mixes −1.7 to −2 dB of extra true-peak
  headroom.

**Music:**
- unchanged.

**Evidence:**
- offline runtime-mix simulations with loudness numbers
  (`PHASE18F1_AUDIO.md`);
- the emulator clips carry the real captured audio.

**Not measured:**
- phone-speaker behaviour.

## M. Energy Crate

**Live on the emulator, Dark and Light:**
- open, reveal, collect;
- duplicate taps;
- HOME during the reveal;
- relaunch;
- cold restart.

All of these pay exactly once.

**Fixes:**
- a quick double tap could skip the reveal and collect in one gesture. The
  reveal now ignores taps for 450 ms (G-20), using a timer (G-29), so it also
  works with reduced motion.
- Opening a crate no longer animates Home underneath (G-25).

The odds and rewards are unchanged, and there is no ad provider.

**Not re-run in 18F.1:**
- simulated POWER CHARGE;
- the Discovery Lab;
- the World / Campaign Complete celebrations (K1-11).

## N. Fresh player vs reset player

| | Profile A (brand-new, light) | Profile B (private reset from level 31, dark) |
|---|---|---|
| Checks | 5/5 PASS | 5/5 PASS |
| Boot | Home 5.97 s; first board 4.49 s after PLAY | — |
| Option B | +1 Hint at level 5; +0 at level 11 (daily cap) | no grant on replays |
| Replay pay | — | +20 / +10 / +0 for 1 / 2 / 3 stars paid before; "STARS 3 / 3" |
| Loss | level 7: lives 5 → 4, streak reset | — |
| Popups | ≤ 2 single-button celebrations (levels 10, 20), none during play | Journey unchanged |

Onboarding consists of one-line captions on the tutorial levels, with no
forced tutorial. Source: QA §3.

## O. Tests

At the final commit:
- `dart format`: clean;
- `flutter analyze`: no issues;
- `flutter test`: 1,974 tests pass;
- campaign reproducible: yes (`generate_campaign.dart --check`).

New in 18F.1:
- the retry snapshot;
- victory moments and the band;
- Option B, including the day cap, the clock moving back and the private
  reset;
- Ohmi placement;
- the tier wave;
- the reveal guard, including reduced motion;
- the small-screen and large-text responsive matrix on levels 1, 190, 420
  and 10000;
- the save-recovery notice;
- opaque cinematic routes;
- tray caching;
- release isolation.

Emulator integration scenes on the final code passed:
- first_a, first_b;
- crate ×2;
- stability;
- 13 "after" clips;
- the fresh-player take.

## P. Emulator performance

**Stability (18 minutes of active play, 8 rounds):**
- RSS 306 → 322 MB, +2.5 % after round 2;
- image cache about 35 MB;
- build median about 3.7 ms and raster about 14.6 ms, flat across rounds.

**Fixes:**
- opaque full-screen scenes (G-25);
- tray caching (G-26);
- static pad outlines (G-27).

**Not changed (K1-08):**
- the HUD and tray rebuild every frame;
- the Home blurs;
- the victory panel recomputes its views every frame.

These are emulator numbers, not phone FPS. Source:
`PHASE18F1_PERFORMANCE.md`.

## Q. APK migration

**Full run on 0cf6eb2:**
- A (b03d404 + v11 reset save);
- B (51bf40d + v12 progress);
- C (fresh install).

All fields were kept: coins, stars, lives and timers, five boosters, Journey
(claimed once, also across a relaunch), Overcharge, events and settings.
Replays and new clears paid correctly, with 0 logcat errors.

**After the production fixes:**
- the release was rebuilt at 5fa1f02 and again at 32fe484 (after G-33);
- A, B and C were repeated on both: the same Home state, no recovery
  notice on a normal load, a clean relaunch and 0 app errors.

**Unreadable or newer saves:**
- they are now announced on Home (G-28) instead of silently becoming a new
  player. The bad file is kept.

Save format: still v12.

## R. Limitations

**Outstanding:**
- No phone verification (K1-12): feel, FPS, heat and speaker.
- No new art: Ohmi poses and world illustrations exist only as handoffs.
- DEV-001/002 not started.
- These are partial:
  - ELEC-002/003;
  - DEV-003;
  - VIC-005/006;
  - OHM-004;
  - LW-005;
  - SND-004;
  - RESP-002;
  - CRATE-004;
  - LIFE-006/007;
  - OVC-008;
  - PERF-005.
- Emulator capture can still break mid-take (K1-09).
- Win callouts pass over the board for about 1.5 s before the panel settles
  (K1-14). There are also small cross-fade and outline notes (K1-15).
- Review pass 3 raised design items for the owner (QA §5):
  - event cards during the win in the first session;
  - several progress systems shown on Home at once;
  - unclaimed Journey rewards;
  - flat 3-star difficulty up to level 22;
  - jargon on the result banners;
  - unexplained replay payouts for the reset player;
  - small booster hints.
  These are core-gameplay and economy decisions, so they were not changed.
- See `PHASE18F1_KNOWN_ISSUES.md` and `PHASE18F1_FINAL_COMPLIANCE.md`.

## S. Fresh-player recording

`build/evidence/phase18f1/fresh_player/SnapCircuit_18F1_fresh_gameplay.mp4`.

- One uncut 13 min 40 s take, recorded at 32fe484.
- Fresh save, from first launch through levels 1–22, ending on Home.
- Automated legal taps, original audio.
- Validator: REVIEW (stills only), 0 bad frames.
- 15.4 fps encoded; distinct updates peak at 16/s.
- One earlier take failed (capture broke at 01:02). It is kept and named.
- Details: RECORDING_VALIDATION §4.1.

## T. Showcase and listening copy

`build/evidence/phase18f1/showcase/`.

| File | Length | Loudness | Peak |
|---|---|---|---|
| Showcase | 4 min 49 s | −21.1 LUFS | −1.2 dBFS |
| Listening copy, normalised | 4 min 52 s | −16.3 LUFS | −0.7 dBFS (one-pass loudnorm overshot −1.5) |

- Both validate with 0 bad frames.
- Every segment is labelled emulator, automated, BEFORE or AFTER.
- The multi-device surge close-up and device activation motion are not
  shown (DEV-001/002 not done).

Also produced: 12 focused before/after cuts (§21.3).

## U. Review ZIP

`build/evidence/phase18f1/SnapCircuit_18F1_Review.zip`. It contains no
videos or APKs, and was scanned for secrets. Contents are listed in
FINAL_COMPLIANCE.

## V. Art handoff ZIP

`build/evidence/phase18f1/SnapCircuit_18F1_Art_Handoff.zip`: 44 files,
about 11 MB. It holds the Ohmi and worlds briefs and references, and no
generated art.

## W/X. APKs

Both are in `build/evidence/phase18f1/final/`.

**Release:** `snap_circuit_phase18f1_32fe484_release.apk`
- SHA-256 `ee0f34a22ca8e9a9dcfce449553e5707d2d1eaecabce972fcc5b9cdf41ca8eba`;
- 0.1.3 (code 4), label "Snap Circuit";
- not debuggable, no QA markers.

**QA:** `snap_circuit_phase18f1_32fe484_QA_profile_isolated.apk`
- SHA-256 `b10a3a2ed5fd68286948e14bbf4c87da3a8cc7219409982672be00e5d4c5ec94`;
- `.test` package, debuggable, simulated ads.

Superseded builds are in `final/superseded/`.

## Y. Commits

The 18F.1 commits are local only: `git log 838d48c..HEAD`. There was no push
and no merge.
