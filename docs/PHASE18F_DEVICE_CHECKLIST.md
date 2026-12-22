# Phase 18F — Owner device checklist (OPPO A72, serial 97dc1f89)

Nothing in Phase 18F was run on the owner's phone. Every result in the
Phase 18F documents comes from the Pixel 10 API 37 emulator
(`emulator-5554`) or host tests. These checks need the phone.

Install commands (PowerShell 5.1). The agent printed them and never ran
them. Also in `docs/PHASE18F_REPORT.md` §W.

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
$dir = "C:\Users\codex\Desktop\ElevateUrBox\SnapCircuit\build\evidence\phase18f\final"
& $adb devices
& $adb -s 97dc1f89 install -r "$dir\snap_circuit_phase18f_51bf40d_release.apk"
& $adb -s 97dc1f89 shell dumpsys package com.elevateurbox.snapcircuit | Select-String "versionCode"
# Optional, a separate app ("SNAP CIRCUIT TEST"); never touches the real save:
& $adb -s 97dc1f89 install -r "$dir\snap_circuit_phase18f_51bf40d_QA_profile_isolated.apk"
```

Never uninstall the release first: uninstalling deletes the save. The
release APK's SHA-256 is
`837236ddfc39e03ee32016d1c37b6c68b87f811c156acddf2a898e08e1620db0`. The release APK upgrades
the installed app in place (same id `com.elevateurbox.snapcircuit`, same
signing certificate as `b03d404`); the save migrates from v11 to v12 on
first launch and keeps a backup.

## 1. Upgrade and save (first, before playing)

1. Note the current level, coins, boosters, hearts and Journey state.
2. Install the release APK with `adb install -r` (command in the report).
3. Open the app: the same level, coins, boosters, hearts (with their
   timer), Journey claims, events, daily and POWER CHARGE state. No new
   player, no reset.
4. Replay a level already paid before the private reset: stars show, no
   coins are added, no "+0".

## 2. Feel (levels 1–30 or the current level)

- [ ] Rotation is quick (≈ 150 ms) with a soft press and seat; no wobble.
- [ ] Long runs show a travelling front; two devices at once feel bigger;
      the completing move feels final.
- [ ] Devices are clearly bigger and each reacts in its own way; switching
      a path off powers them down.
- [ ] Ohmi stands beside the board on tall boards, reacts to big moves and
      looks worried near the last moves, never covering tiles.

## 3. Victory and streak

- [ ] PERFECT / CLUTCH / OVERCHARGED wins look different; the moment text
      is readable over the board.
- [ ] From level 6 the OVERCHARGE meter appears. Each first clear of a
      level adds a cell (replays do not); Out of Moves or leaving after a
      move resets it; five in a row is OVERCHARGED!
- [ ] The coin counter never jumps back.
- [ ] Journey Rewards, Power Spin and POWER CHARGE: the header number
      changes only when the flying coins arrive.

## 4. Living World

- [ ] Home shows the next objective under the sector bar.
- [ ] Clearing a milestone level shows the object in the victory and it is
      lit at Home.

## 5. Sound (media volume normal, then low)

- [ ] Tap/rotate/snap vary subtly; nothing clicks harshly.
- [ ] Home music is warmer than gameplay; a Hard/Super Hard level adds a
      low drone; the last moves add a quiet pulse; no jumps or seams.
- [ ] Music off, sound off and haptics off each work alone.

## 6. Accessibility

- [ ] System font size at the largest setting: no clipped HUD text.
- [ ] Reduced motion (Android "Remove animations"): hearts only fade, the
      island stands still.

## 7. Performance (the emulator cannot answer this)

- [ ] Home island and a Super Hard victory: smooth on the phone? Report
      any stutter with the level number.
- [ ] Battery/heat after 15 minutes of play.
- [ ] A move that powers several devices on a large board (e.g. a level
      in the 70s with three networks): any hitch? The emulator showed a
      higher cost for the slowest frames there (PERFORMANCE §2).
- [ ] Optional: a phone screen recording at 30 fps for the showcase (the
      emulator capture peaks at 19 distinct frames per second).

Report results to the agent with the level numbers and, if possible, a
screen recording from the phone.
