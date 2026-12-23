# Phase 18F.1 — Owner test checklist (OPPO A72, serial 97dc1f89)

Nothing in Phase 18F.1 ran on the owner's phone. Every result in the 18F.1
documents comes from the Pixel 10 API 37 emulator (`emulator-5554`) or from
host tests. These checks need the phone.

## Install (PowerShell 5.1)

The agent printed these commands and never ran them.

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
$dir = "C:\Users\codex\Desktop\ElevateUrBox\SnapCircuit\build\evidence\phase18f1\final"
& $adb devices
# Optional: note the installed version first.
& $adb -s 97dc1f89 shell dumpsys package com.elevateurbox.snapcircuit | Select-String "versionCode|versionName"
# Upgrade in place. -r keeps the app's data. NEVER uninstall first: that deletes the save.
& $adb -s 97dc1f89 install -r "$dir\snap_circuit_phase18f1_5fa1f02_release.apk"
& $adb -s 97dc1f89 shell dumpsys package com.elevateurbox.snapcircuit | Select-String "versionCode|versionName"
# Optional: the QA app ("SNAP CIRCUIT TEST"). It installs beside the real app and never touches its save.
& $adb -s 97dc1f89 install -r "$dir\snap_circuit_phase18f1_5fa1f02_QA_profile_isolated.apk"
```

**Release APK**
- SHA-256: `9cfe54802975d2df7e3409c2c5440b4e146324e278e9a75d4ebedf3b2be08c51`
- Version: 0.1.3, versionCode 4.
- Signed with the same certificate as the b03d404 and 51bf40d releases.
- It installs over either of them in place. The emulator verified this for
  both (`PHASE18F1_UPGRADE_VERIFICATION.md`).

To check the hash before installing:
`Get-FileHash "$dir\snap_circuit_phase18f1_5fa1f02_release.apk" -Algorithm SHA256`

**QA APK**
- SHA-256: `8c390e69c2331a418cce5a6632ca4d1d0cda4493caa1ac548f81735000a6f013`

## 1. Upgrade and save (first, before playing)

- [ ] Before installing, note the current level, coins, the five booster
      counts (Store), lives and timer, Journey state, and the theme and
      haptics settings.
- [ ] After `install -r`, everything above is unchanged. Lives may have
      regenerated if the timer ran out during the install. There is no new
      player, no reset and no maintenance screen.
- [ ] Replay a level that was already paid in full. It shows "STARS 3 / 3",
      adds no coins and shows no "+0".
- [ ] Journey: rewards already claimed are not offered again. CLAIM pays
      once, and still shows CLAIMED after closing and reopening the app.

## 2. Retry and lives (§7)

- [ ] Run out of moves on purpose. Out of Moves shows your lives; after
      RETRY one heart cracks and the count drops by one. No number ever
      goes up or flickers during the crack.

## 3. Victory and Overcharge (§9, §11)

- [ ] The victory panel puts the level result first. The achievement
      (PERFECT CIRCUIT, CLUTCH, …) sits clearly below it, and nothing
      covers devices.
- [ ] Win five new levels in a row without resetting. The fifth win grants
      **one Hint** ("OVERCHARGED"). A second five-streak on the same day
      grants nothing. There is no Free Turn reward, no new currency and no
      ad prompt.
- [ ] If this phone had the private reset: replayed (already played)
      levels never grant the Overcharge Hint.

## 4. Electricity, devices and Ohmi (§10, §12)

- [ ] The completing move sends a bright wave along the whole path,
      including with the phone's battery saver on (reduced quality).
- [ ] Ohmi stands beside the board, never over tiles. He looks relieved
      after a narrow win.

## 5. Living World (§14)

- [ ] At level 1, the plaza ring around Ohmi lights up after the first
      circuit.
- [ ] Empty building pads show a faint dashed outline until their building
      arrives.

## 6. Energy Crate (§16)

- [ ] Home → EVENTS → a ready crate → OPEN CRATE. A quick double tap must
      not skip the reveal: you always see the contents before COLLECT.
- [ ] Press HOME during the reveal and come back. COLLECT is still there,
      and the reward is paid once.

## 7. Small screens and large text (§17)

- [ ] System font size at the largest setting: Home still shows PLAY,
      and Out of Moves still shows RETRY.
- [ ] Android "Remove animations" on: a reward screen (Journey claim or
      Power Spin) closes with COLLECT and with the Back gesture.

## 8. Sound (§13)

- [ ] Media volume normal, then low: nothing clicks harshly. Music off,
      sound off and haptics off each work on their own.

## 9. Performance (the emulator cannot answer this)

- [ ] Smoothness on Home, on a large level (for example 190), and during
      a victory. Report any stutter with the level number.
- [ ] Battery and heat after 15 minutes of play.
- [ ] Optional: a phone screen recording. The emulator capture is
      unreliable (K1-02, K1-09).

## 10. Not re-checked on the emulator in 18F.1 (K1-11)

- [ ] Simulated POWER CHARGE (QA app only), the Discovery Lab, and the
      World / Campaign Complete celebrations still open and close
      normally.

Report the results with level numbers and, if possible, a screen recording
from the phone. Nothing here counts as owner acceptance until the owner
reports it.
