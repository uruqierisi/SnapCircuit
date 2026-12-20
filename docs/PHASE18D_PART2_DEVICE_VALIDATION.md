# Phase 18D Part 2 — Physical device validation

_Closed 2026-12-20. Device: owner's OPPO A72 (CPH2067), serial
`97dc1f89`, Android 11 / ColorOS 11.1, SDM665 / Adreno 610, 3.7 GB RAM,
1080×2400 at 60 Hz. The thermal service reports a "Thermal Status 6"
from a misread battery sensor; skin, CPU and GPU readings were normal._

## Status at closeout

| Area | Status | Evidence |
|---|---|---|
| Device detection and specs | **Verified** | `oppo/baseline/BASELINE_NOTES.md` |
| 18D release install over 18C2, progress kept | **Verified** | apksigner cert match, `install -r`, Home screenshot after |
| Performance (Home, victory hold, gameplay) | **Verified, partial** | `PHASE18D_PART2_PERFORMANCE.md` |
| Part 2 release install (`02f9c95`) | **Owner-reported** | owner ran `adb install -r`, "Success" |
| Three-build matrix, all scenes, 3 runs | **DEFERRED BY OWNER** | scripts ready: `build/p2/matrix3.sh` |
| Light Mode scene measurements | **DEFERRED BY OWNER** | in `matrix3.sh` |
| Cold start (3 builds) | **DEFERRED BY OWNER** | `scripts/device/record_cold_start.py` |
| 15–20 min session with background/resume | **DEFERRED BY OWNER** | `integration_test/phase18d_session_test.dart`, `build/p2/session_run.sh` |
| Sound and haptics evidence | **DEFERRED BY OWNER** | audio QA scene with haptics steps, `build/p2/audio_run.sh` |
| Regression scenes on the phone | **DEFERRED BY OWNER** | `build/p2/qa_run.sh` (failure, boosters, lives, journey, crates) |
| Physical recordings, both themes, showcase | **DEFERRED BY OWNER** | `build/p2/rec_batch.sh` |

The phone was connected three times during Part 2. Each session ended
because the laptop's battery ran low, and the owner then deferred the
remaining physical validation to a dedicated computer. No result in the
deferred rows is claimed.

## Installs on the owner's phone

1. **18C2 → 18D** (by Claude, before Part 2 measurements): the installed
   APK was pulled (`installed_personal_base.apk`, equal to the 18C2
   release), both certificates compared with apksigner (CN=Android
   Debug, SHA-256 `afe24c4c…c008f`), then `adb install -r
   snap_circuit_phase18d_5aec1ec_release.apk` → Success.
   `firstInstallTime` 2026-12-13 kept, progress intact (level 870,
   coins 14425 after the owner played).
2. **18D → Part 2** (by the owner, owner-reported): `adb install -r
   build/evidence/phase18d_part2/final/snap_circuit_phase18d_part2_02f9c95_release.apk`
   → Success. Before handing over, the APK was checked: package
   `com.elevateurbox.snapcircuit`, label "Snap Circuit", icon
   `res/BW.xml`, the same certificate as the installed 18D release.
   SHA-256 of the APK `ad82100f…60ab11`.

## Incidents

- **Hint booster mistap** (documented in `BASELINE_NOTES.md`): one
  automated tap reached the personal app during the first session; the
  state check afterwards is recorded there.
- **Unplugged three times** (laptop battery): jobs were stopped each
  time and partial runs marked `*.aborted_unplugged`.
- **Media volume:** raised to 8 once with the owner's permission; the
  phone was unplugged before it was restored and the owner restored it
  to 0. It was not raised again.

## Checklist for the deferred session

On a computer that can stay powered, with the OPPO connected:

1. `adb devices -l`; confirm the personal app's `lastUpdateTime`.
2. `build/p2/pipeline.sh` (session, audio/haptics, regression scenes),
   then `build/p2/pipeline_b.sh` (recordings in both themes, 18D
   "before" victories, showcase, three-build matrix). About 5–6 hours.
3. Cold start: `python scripts/device/record_cold_start.py` with the
   three release `.test` APKs.
4. Owner's manual sound/haptics checks (below).

## Owner manual checks (sound, haptics, feel)

Automated evidence can only show that the game requested a sound or
vibration, that the mixer produced audio, and that the vibrator service
received the request. Only the owner can confirm what is heard and felt.

| # | Do this | Expect |
|---|---|---|
| 1 | Open the game | Music starts on Home |
| 2 | Rotate tiles | A click per rotation and a light tick |
| 3 | Connect a device | A rising chime and a light tap |
| 4 | Win a level | Victory sound, a chime and light tap per star, coin count-up |
| 5 | Win a Super Hard level | The overcharge flash after the stars |
| 6 | Run out of moves | Failure sound and a firm buzz; +5 MOVES costs 75 coins once |
| 7 | Use Undo or Hint | Booster sound and a light tap |
| 8 | Settings → Haptics off, rotate | Sound continues, no vibration |
| 9 | Settings → Sound off | No effects; music unaffected |
| 10 | Settings → Music off | Music stops; effects still play |
| 11 | Leave with Home and return | Music resumes once, not doubled |
| 12 | Normal media volume | Comfortable level; nothing is boosted in the game |
