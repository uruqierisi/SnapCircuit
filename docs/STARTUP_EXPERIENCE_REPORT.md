# Startup experience redesign (D-062)

_2026-12-13, branch `feature/post-5.5-commercial-development`. The owner
review rejected the Phase 9 studio intro on the OPPO A72._

## 1. What the owner saw, and the cause

| Complaint | Cause | Fix |
|---|---|---|
| Unexplained vertical line | The old intro's "current" line and the splash charge bar, drawn in isolation on an empty screen | Both deleted |
| Prolonged blank screens | Native navy window, then a 1.0 s mostly-empty title, then a 0.9 s brand beat that waited on a timer | One continuous 1.8 s animation; nothing waits on a timer |
| Dark to white jump | Android `NormalTheme` used `?android:colorBackground`, white in light mode, for the window behind Flutter | Navy in all four style variants |
| Loading bar, artificial waiting | `SigSplash` charge bar with a fixed 900 ms beat | Removed; the save loads in parallel, and Home only waits if the save is slower than the animation |

## 2. The new sequence

All frames are on Midnight Navy (`#080F1E`), the same colour as the native
launch window and the iOS launch screen.

1. **0–0.8 s, studio.** "ElevateUrBox" in Space Grotesk Bold, a hairline,
   and PRESENTS. A cyan-to-white light sweep crosses the name.
   "Created by elevateurbox.com" fades in discreetly at the bottom, then out.
2. **0.7–1.3 s, energy.** Six circuit traces race in from the screen edges
   with glowing spark heads. Four end on pads with small spark bursts. Two
   are routed into the official symbol's two terminal rings, and arrive
   together.
3. **1.3–1.55 s, reveal.** A flash ring and nine-ray sparks fire at the
   terminals. The official logo (the unaltered PNG) scales in from 90 % with
   a slight settle over a halo.
4. **1.55–1.8 s, hold.** The traces dim to 40 %, and the logo and halo rest.
5. **Then** Home fades in over 0.42 s. Home has no attribution.

| Setting | Behaviour |
|---|---|
| Reduced motion (app setting or system) | Studio still for 0.65 s, logo still for 0.65 s, then a cut to Home |
| Returning from a level | Goes straight to Home; the intro never replays |
| Save load error | The existing error message on navy |

Code: `lib/features/menu/intro/`:
- `intro_timeline.dart` holds the pure timing and layout.
- `intro_painter.dart` draws traces, sparks, halo, flash and the logo.
- `sig_startup_intro.dart` is the widget.

The launch screen is `lib/features/menu/sig_launch_screen.dart`.

## 3. Verification

| Check | Result |
|---|---|
| `dart format`, `flutter analyze` | Clean / no issues |
| `flutter test` | **779 passed** (+9). The new tests cover the timeline and layout at 3 screen sizes, all 51 frames painting without error, a cold start reaching Home after intro plus fade, a slow save, reduced motion and no replay after gameplay. The smoke test was updated. |
| Rendered frames (test renderer, 393 × 873) | Reviewed. No stray lines, the logo ground is invisible, and no trace crosses the wordmark. |
| Release APK, isolated id `com.elevateurbox.snapcircuit.test` | Built: `build/evidence/startup/snapcircuit-test-release.apk` (51.6 MB) |
| **OPPO A72 cold-start recording and timings** | **PENDING. The phone is not connected** (`adb devices` is empty since the Phase 9 run). No recording exists yet, and none has been simulated. |

### Recording procedure (ready)

Unlock the phone, keep it plugged in and on the launcher, then run:

```bash
python scripts/device/record_cold_start.py --device 97dc1f89 \
  --apk build/evidence/startup/snapcircuit-test-release.apk \
  --out build/evidence/startup --runs 3 \
  --adb "$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" \
  --aapt "$LOCALAPPDATA/Android/Sdk/build-tools/36.0.0/aapt.exe"
```

For each run, the script:

1. force-stops the test app, for a true cold start;
2. records the screen;
3. taps the "SNAP CIRCUIT TEST" launcher icon, found with uiautomator;
4. records the system `Displayed` time (process start to first frame);
5. classifies every video frame as launcher, navy, white or Home.

Results go to `cold_start_runs.json`:

- `launch_to_home_ms`;
- `white_frames_during_startup` (must be 0);
- a frame-by-frame sequence string.

The recording frame rate only limits timing precision. It is not a measure
of rendering performance.
