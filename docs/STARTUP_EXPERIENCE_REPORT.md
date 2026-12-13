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
| OPPO A72 cold-start recordings (release, isolated `.test` id) | **3 recorded**, see §4 |
| Emulator (Pixel 10, API 37) after the system-bar fix | 14 screenshots during a cold start: navy, then intro, then Home; **no white bar in any frame** |

## 4. OPPO A72 results (2026-12-13)

Recorded with scrcpy 5.0.1, because ColorOS blocks `screenrecord` for the
adb shell. Each run was launched through the launcher intent, because the
TEST icon sits on the second home page. The recording frame rate (30 fps)
only limits the timing precision to about 33 ms; it is not a measure of
rendering speed.

| Run | System "Displayed" (process start to first window frame) | First navy frame to Home | White full-screen frames | White navigation-bar frames |
|---|--:|--:|--:|--:|
| 1 (first launch after install) | 2609 ms | 4200 ms | 0 | 68 |
| 2 | 1059 ms | 2800 ms | 0 | 22 |
| 3 | 1172 ms | 2867 ms | 0 | 24 |

Frame review of run 2 (`before_bar_fix/cold_start_2_sheet.png`):

| Time | What shows |
|---|---|
| 0–0.73 s | Plain navy native window while the engine starts. Not an added wait. |
| 1.0 s | "ElevateUrBox · PRESENTS" with the sweep, and the website at the bottom |
| 1.5–1.9 s | Traces and sparks race in |
| 2.0 s | Flash ring and sparks at the terminals; the logo scales in |
| 2.2–2.3 s | Logo hold |
| 2.5–2.9 s | Fade into Home; Home is fully shown at 2.87 s |

So the Flutter sequence takes about 2.1 s (1.8 s of animation and a 0.33 s
fade). The remaining time is the native start.

**Defect found on the device and fixed.** On Android 11 the launch window
drew a **white system navigation bar** for about 0.75 s (22–24 frames)
before Flutter's first frame. It is a light flash at the bottom of the
screen, which a full-screen check misses, so the script now also checks the
bar strip.

Fix (commit after `c9c1bae`):
- `statusBarColor` and `navigationBarColor` are navy in the launch and
  normal themes, in all four style variants.
- During the intro, Flutter sets the same colours through an
  `AnnotatedRegion`.

The emulator check passes. **Re-recording on the OPPO is queued**, because
the phone was disconnected (laptop battery) before the fixed build could be
recorded.

Your production app was recorded before the runs:
- `versionName` 0.1.0;
- `lastUpdateTime` 2026-12-13 13:37:31.

The only install was `install -r` of the `.test` package, and nothing was
uninstalled or cleared. A re-check of `lastUpdateTime` is queued with the
re-recording.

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
