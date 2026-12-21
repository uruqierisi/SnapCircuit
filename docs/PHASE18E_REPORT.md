# Phase 18E: multi-energy circuits, flow polish and POWER CHARGE

_Branch `feature/phase-18-premium-quality`. Owner brief "Phase 18D Part 2
closeout + Phase 18E", 2026-12-20. Not pushed, not merged, Phase 19 not
started. Decisions D-093 to D-097._

The owner's OPPO A72 was not used in this phase, as the brief instructs.
Everything below was verified on the host (tests, renders) and on the
Android emulator (`Pixel_10_API_37`). Nothing here was heard or felt on a
phone.

## 1. Phase 18D Part 2 closeout

Closed in `6bc3776` (docs, OPPO performance, deferred device checks). The
owner installed the Part 2 release APK (`02f9c95`) on the OPPO themselves.

## 2. Eight energy identities (D-093)

The board already gave each **logical channel** (`ChannelId` 0…2; a
level uses one, two or three) its own colour. Phase 18E keeps that rule
and maps each channel of a level onto one of eight **energy identities**.
A network is one channel, so it always shows one identity. Two
identities never share a network, and a level never shows an identity it
has no channel for. Topology, solutions, sources, move limits, stars,
seeds and level ids are untouched. `dart run tool/generate_campaign.dart
--check` still reports the campaign file reproducible.

Central definitions: `lib/game/energy/energy_kind.dart` (pure Dart: name,
unlock level, motion, secondary shape) and
`lib/app/theme/energy/energy_tones.dart` (light, body and core colour per
theme).

| Identity | Unlock | Motion of the travelling pulse | Shape chip | Dark light / body | Light light / body |
|---|---|---|---|---|---|
| Electric Blue | 1 | sharp arcs | circle | `#2F8BFF` / `#0A55C8` | `#1478F5` / `#0B5FD0` |
| Solar Orange | 1 | flowing sparks | diamond | `#FFA126` / `#C25E00` | `#FF9300` / `#D06400` |
| Plasma Green | 21 | continuous flow | square | `#34F08A` / `#0B8040` | `#1FE37A` / `#0C8F46` |
| Quantum Purple | 51 | double pulses | hexagon | `#C9A0FF` / `#7440DE` | `#BF8BFF` / `#6E36D6` |
| Reactor Red | 101 | rhythmic waves | pentagon | `#FF4A3A` / `#B32A1E` | `#F43A2C` / `#C42B1F` |
| Cryo Cyan | 201 | travelling shimmer | cross | `#2EEBFF` / `#00839F` | `#12DFFF` / `#0090B0` |
| Golden Energy | 351 | luminous motes | spark (4-point star) | `#FFE93D` / `#9A7E00` | `#FFDF1A` / `#A68A00` |
| Fusion Pink | 501 | alternating sweep | triangle | `#FF58BD` / `#B8176F` | `#FF42AE` / `#C4167A` |

Each identity drives the source, the powered conductor, its inner
highlight (core colour), the travelling pulse, junction and device
sparks, the destination tag and the board's charge rim. Multi-channel
tiles keep their shape chips, so identity never relies on colour alone.

**Tuning departures from the brief's starting colours** (all measured):

- Reactor Red was moved to a scarlet, at least 10° of hue from the danger
  red, so a powered network never reads as an error.
- Golden Energy was moved to a lemon, at least 7° from the coin gold, so
  it never reads as a reward.
- Quantum Purple is lighter and Electric Blue deeper. Under deuteranopia
  the starting pair was indistinguishable (ΔE 0.6).

**Accessibility** (`test/app/theme/energy_tones_test.dart`):

- Light colour against the tile casing ≥ 3:1 (WCAG 1.4.11) in both themes.
- Body colour against the tile face ≥ 1.8:1, and core against body ≥ 3:1.
- Machado colour-vision simulation:
  - Every pair that can share a board keeps ΔE ≥ 17 under protanopia,
    deuteranopia and tritanopia.
  - Pairs that cannot reach that (Blue/Cyan, Blue/Purple, Orange/Gold,
    Orange/Red, Green/Red, Green/Cyan, Purple/Pink, Purple/Cyan) never
    appear together when a clash-free set exists. That is checked over
    more than 19,000 level assignments.

An equipped cosmetic palette (Looks shop) still wins over identities.

## 3. Introduction and world palettes

`EnergyAssignment.forLevel(number, channels)` is deterministic: the same
level always shows the same identities after a restart, retry, relaunch,
theme change or save restore.

- Levels 1–20 use only Blue and Orange. Each new identity leads within 30
  levels of its unlock (Green 21, Purple 51, Red 101, Cyan 201, Gold 351,
  Pink 501).
- The leading identity never repeats on consecutive levels.
- After World 1, each world favours its own palette, built from the real
  world names:

| World | Palette (lead first) |
|---|---|
| 1 Starter Power Grid | all unlocked, in rotation |
| 2 Relay District | Blue, Orange, Green |
| 3 Robotics Laboratory | Cyan, Orange, Pink |
| 4 Battery Factory | Green, Gold, Blue |
| 5 Neon Network | Pink, Cyan, Gold |
| 6 High Voltage Station | Purple, Gold, Green |
| 7 Industrial Automation | Orange, Blue, Pink |
| 8 Solar Research Facility | Gold, Red, Cyan |
| 9 Fusion Laboratory | Pink, Gold, Green |
| 10 Underground Power Vault | Red, Gold, Blue |
| 11 Quantum Circuit Center | Purple, Orange, Green |
| 12 Autonomous City | Blue, Green, Pink |
| 13 Magnetic Core | Red, Blue, Pink |
| 14 Orbital Power Station | Blue, Gold, Pink |
| 15 Deep Energy Reactor | Red, Gold, Purple |
| 16 Cryogenic Laboratory | Cyan, Pink, Red |
| 17 Electric Megacity | Pink, Blue, Gold |
| 18 Advanced Fusion Grid | Pink, Green, Orange |
| 19 Infinite Power Network | Green, Purple, Gold |
| 20 Ultimate Circuit Core | Gold, Cyan, Pink |

No world palette holds a confusable pair. A one-channel level shows one
identity. Campaign mix: 2,958 one-channel, 5,411 two-channel and 1,631
three-channel levels.

## 4. Electrical flow polish (D-095, D-096)

- **Connection:** unchanged travelling front (flow depth). The new pulse
  shape per identity, sparks at junctions and devices, and the
  connection sound now in the identity's voice.
- **Break:** power leaves the logical state at once. Up to three
  discharge sparks, 40 ms apart, fire where it dropped while the light
  fades in 0.22 s. Input is never held.
- **Chain:** several devices lit by one move play rising notes a beat
  apart (Phase 18D, kept) with their light haptics.
- **Victory surge:** a ±120 ms flash whose step shrinks on deep circuits,
  so the whole surge lasts **290–440 ms on every board**. Before, deep
  boards ran up to about 2 s, under the victory panel. Same colours and
  blend, no white flash, off under reduced motion. The panel still
  opens 480 ms after the surge starts.
- **Loops:** the Part 2 loop pulse fix is unchanged.

## 5. Ohmi

- **New:** the antenna reacts to the mood. A soft glow around the approved
  bulb brightens and pulses for excitement, is faint at rest and goes
  dark when Ohmi is sad or sleepy. It follows the existing hover clock.
- POWER CHARGE gives Ohmi new staging: operating the generator, watching
  the charge, cheering, and celebrating the full charge.
- Blinking, eye tracking, idle sway, 13 acts and the drawn faces are from
  Phases 18C–18D.
- **No new poses.** The only generator available (Figma AI) accepts text
  only, and text-only Ohmi attempts drifted from the approved design
  twice before. No recolour, upscale or transformed pose is presented as
  new art.
- The regeneration package, with the 12 requested poses, proportions,
  prompt template and integration rules, stays in
  `design-references/phase18d/ohmi/` for a reference-conditioned tool.

## 6. Sector, World and Campaign Complete (D-097)

Campaign Complete now reads above World Complete, from the ignite moment:

- a warm gold backdrop;
- a gold halo ring and an orbit of 18 gold motes behind the Ultimate
  Circuit Core;
- a 4.2 s reveal instead of 3.4 s.

The Core, real level and star counts, trophy and Ohmi are kept. Sector
and World scenes are unchanged from Phase 18D. All three were reviewed
at 320×568, 360×740, 390×844 and 412×915, at text 1.0 and 1.3: no
clipping and no oversized gaps.

World islands stay 384² masters. 768² masters need a reference-conditioned
generator, and an upscale is not presented as new art.

## 7. POWER CHARGE (D-094)

An optional daily rewarded-video event in an original generator lab (new
backdrop `power_charge_lab.webp`, Figma AI within included credits;
chambers, fills, currents, lights and surge are drawn in code).

- **Header:** "POWER CHARGE" with "Watch optional videos to charge the
  generator and earn rewards.", a real countdown to the local midnight
  reset, and a 48 dp Close button labelled for accessibility.
- **Rewards** (`PowerChargeConfig`):

  | Video | Reward |
  |---|---|
  | 1 | 15 coins |
  | 2 | 25 coins |
  | 3 | 40 coins and 1 Hint (a full Hint slot pays its coin value instead) |

- **States:** ready, loading, showing, reward pending, charging (fill →
  current → milestone light → reward flight → balance), milestone 1,
  milestone 2, all complete (surge, Ohmi celebrates, "come back
  tomorrow"). Also unavailable (no fill), offline, interrupted, closed
  early, failed, and the daily reset (the screen follows it while open).
- **Timing:** the next video never starts by itself.
- **Reward safety:**
  - Paid only on `AdCompleted` with a token never paid before.
  - Coins, Hint, token and chamber count are written as one save.
  - Rapid taps request one video.
  - Closing early, interruption, no fill, offline and failure pay
    nothing.
  - The day counter is shared with the other voluntary videos.
  - Old saves load unchanged (`presentedDay` is optional).
- **Automatic presentation:**
  - Only at NEXT after a won campaign level, after the victory and any
    milestone celebration, after three wins this session.
  - At most once per local day; the day is saved before the screen opens.
  - Never during play, after a failure, during a retry, over a purchase,
    another modal or a challenge.
  - That break skips its interstitial.
- **Home:** the rail's generator button shows each chamber's charge and a
  dot while charges remain. Its label reads "Power charge, N of 3 charges
  left today". It does not animate continuously, to protect Home's frame
  rate.

## 8. Advertising status

| Build | Provider | POWER CHARGE |
|---|---|---|
| Release (`flutter build apk --release`) | `NoAdService` (always, `kReleaseMode`) | hidden, like every ad placement |
| QA APK (profile, `SNAP_DEV_ADS=true`, id `…snapcircuit.test`) | `DevAdService` (simulated) | shown, labelled "QA BUILD · SIMULATED VIDEOS · NOT REAL ADS"; the fake sheet says "DEVELOPMENT TEST AD" |

There is no real ad SDK and no ad unit id in the project. Production
needs:

- the owner's ad network account and unit ids;
- a consent flow (UMP, ATT on iOS);
- age and audience settings;
- server-side reward verification if the network offers it.

No interstitial was added and none is forced. There are no countdowns
that pressure the player and no paid actions.

## 9. Economy

- Voluntary videos are still at most three a day.
- Their ceiling moves from 60 coins and a Hint (Watch & Earn) to 80 coins
  and a Hint (POWER CHARGE), +20 coins a day. It applies only in a build
  with a real ad provider; release builds have none.
- Unchanged: booster prices, store and purchase prices, level rewards,
  Power Spin odds, crates, lives and dailies.

## 10. Sound (D-095)

- Eight connection variants, one per identity, at the same −20.9 dBFS
  RMS as `connect`. No gain was raised.
- POWER CHARGE has three sounds: chamber fill, milestone and full charge
  (the full charge at the sector-complete loudness).
- All are synthesised by `tool/audio/generate_sfx_18e.py`.
- None has been heard on a phone yet.

## 11. Performance

- The gameplay palette is memoised: the board painter rebuilds only when
  the level or theme changes.
- The surge's deepest flow depth is memoised per scene, and break sparks
  are capped at three.
- The scene clock stops under reduced motion, and the countdown timer
  runs only while the screen is open.
- Phase 18D Part 2 caches are untouched: the board raster, SigStill,
  backdrop and HUD.
- Emulator frame statistics per scene are in
  `build/evidence/phase18e/showcase/logs/*.drive.log` (`SCENE frames`).
  They come from a software-rendered emulator and say nothing about a
  phone's frame rate. No 60 FPS claim is made.

## 12. Tests

`flutter test`: **1661 passed, 0 failed** (1643 before Phase 18E).
`dart format` clean, `flutter analyze` no issues, campaign
reproducible (`generate_campaign.dart --check`). New suites:

- energy assignment, tones and CVD, level energy;
- Power Charge model, flow and renders;
- energy sounds, break discharge and surge length;
- Ohmi antenna.

The Watch & Earn tests now run with POWER CHARGE switched off, keeping
their coverage.

## 13. Deferred physical-device checks (OPPO A72)

1. Install `snap_circuit_phase18e_<rev>_release.apk` with
   `adb install -r` (same id and certificate as `02f9c95`).
2. Play levels 1–30, 72, 101, 201, 351 and 501. Identities should be
   readable in sunlight in both themes, Red should never read as an
   error, and Gold never as a coin.
3. Listen to the eight connection voices, the discharge and the
   POWER CHARGE sounds at normal media volume.
4. Check the haptics: connection, chain, and the full charge (heavy).
5. Measure frame timing on a Super Hard victory with the new surge
   length.
6. Exercise POWER CHARGE with the QA APK (`…snapcircuit.test`, beside
   the player's app): three charges, closed early, offline, and
   automatic presentation after three wins.

## 14. Emulator showcase (runtime footage)

Recorded on the Pixel 10 API 37 emulator with scrcpy in real time (no
frame interpolation or duplication; variable frame rate as captured).
Device tests use the isolated `…snapcircuit.test` profile, so no save
was touched. Every scene run passed.

- Scenes: `integration_test/phase18e_showcase_test.dart` (18E) and
  `integration_test/phase18_hardware_scenes_test.dart` (home, map,
  failure, boosters, store, spin, crate, journey; rebuilt from 18E code).
- Output, in `build/evidence/phase18e/showcase/` (gitignored):
  `phase18e_showcase.mp4` (original audio, 29:33),
  `phase18e_showcase_listening_copy.mp4` (−16 LUFS, listening only),
  `MANIFEST.md` / `MANIFEST.json` (timestamps), `captioned/` (46 clips),
  `contact_sheets/` (one sheet per clip), `video/` and `logs/` (raw).
- Simulated rewarded videos are captioned **SIMULATED QA VIDEO (NOT A REAL AD)**.
- Honest gaps: the brief's “loops” item has no isolated clip; it is
  only visible inside the energy clips. The offline POWER CHARGE state cannot
  be forced on the emulator without cutting its network, so it is shown
  in host renders (`test/features/ads/power_charge_render_test.dart`)
  rather than footage. Emulator frame rates are not device performance.
- Capture notes: two recordings of the light-theme victories were
  corrupted by the emulator's hardware H.264 encoder, and an H.265 retry
  came out at 228×512. The kept recording uses the emulator's software
  H.264 encoder at full 1080×2424.

## 15. One-time owner campaign reset (D-098)

A temporary maintenance APK restarts the owner's campaign at level 1 and
keeps coins, all five boosters, lives and their timers, purchases,
cosmetics, settings, daily rewards, Power Spin, POWER CHARGE, events,
crates and Journey Rewards claims exactly.

- **Save v11** adds `progress.rewardedStars`, so a replay never pays a
  first-clear reward twice, and an old level never counts as new for
  events. Claimed Journey nodes stay claimed.
- **Backup:** the exact save is copied to
  `save.campaign_reset_backup.json` and validated before anything
  changes. A journal makes an interrupted reset recoverable, and restore
  is byte for byte. A second reset is refused, and after the owner
  confirms, restore is no longer offered.
- **Maintenance screen:** shown only in the build made with
  `--dart-define=SNAP_MAINTENANCE=true`. The normal release contains
  none of it (checked in `libapp.so`).
- **Version 0.1.1 (code 2):** older builds (code 1) cannot be reinstalled
  over save v11 by accident.
- **Tests:** 27 new (reset rules, backup and recovery, screen); the
  suite is now 1688 passed.
- **Emulator chain** (screenshots in `build/evidence/phase18e/maintenance/`):
  1. 18D Part 2 at level 347.
  2. Maintenance APK: reset, then restore, then reset again.
  3. Game at level 1, coins and inventory kept.
  4. Reset confirmed, then the normal release installed over it.
  5. A reinstall of 18D Part 2 is refused.
