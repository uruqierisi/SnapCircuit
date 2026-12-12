# SNAP CIRCUIT — Phase 0 Completion Report

_Date: 2026-12-12 · Scope: environment, foundation, technical validation. No gameplay implemented._

> **Addendum (post-approval, 2026-12-12):** The owner approved Phase 0. The
> application id is now **`com.elevateurbox.snapcircuit`** on Android and iOS
> (D-014). This report keeps the provisional ids it was written with. Owner
> decisions are recorded in `docs/DECISIONS.md` (D-002, D-005, D-014 to D-017).
> Re-validation results are in `docs/PROJECT_STATUS.md`. The reference inventory
> is in `docs/DESIGN_REFERENCES.md`.

## 1. Summary

| # | Acceptance criterion | Result |
|---|---|---|
| 1 | Flutter and Dart configured | ✅ Flutter 3.47.5 stable / Dart 3.13.4, `flutter doctor`: no issues |
| 2 | Android tooling operational | ✅ SDK, licenses, emulator verified |
| 3 | Project builds | ✅ Android debug APK, Web |
| 4 | Flame initialises | ✅ unit, widget and on-device tests |
| 5 | Smoke-test app launches | ✅ emulator, no exceptions in logcat |
| 6 | Light and Dark themes work | ✅ toggle verified and persisted across restart |
| 7 | Static analysis passes | ✅ `No issues found!` |
| 8 | Automated tests pass | ✅ 19/19 unit/widget, 1/1 integration on emulator |
| 9 | Android debug APK | ✅ built |
| 10 | Architecture documented | ✅ `docs/ARCHITECTURE.md`, `docs/DECISIONS.md` |
| 11 | CLAUDE.md and AGENTS.md | ✅ (CLAUDE.md imports AGENTS.md) |
| 12 | Future iOS requirements documented | ✅ `docs/SETUP.md` §7 |
| 13 | No production gameplay | ✅ only a throwaway probe square |

**iOS build verification: ⏳ PENDING.** The host is Windows, so iOS cannot be compiled here. This is not a pass.

## 2. Detected operating system and environment

- **OS:** Windows 11 Pro, version 10.0.26300 (26H2), x64. Locale en-US.
- **Shells:** PowerShell 5.1, Git Bash.
- **Disk:** ~111 GB free on C:.
- **WSL:** present (Ubuntu, kali-linux, docker-desktop) and deliberately **not used**. The whole toolchain is Windows-native (D-003).
- **Project location:** `C:\Users\codex\Desktop\ElevateUrBox\SnapCircuit` (project root, package `snap_circuit`).

## 3. Tool versions (verified by command output)

| Tool | Version | State |
|---|---|---|
| Flutter | 3.47.5 stable (framework 6a19cca564, 2026-09-17) at `C:\dev\flutter` | pre-installed; kept (see §11 decision 2) |
| Dart | 3.13.4 stable | bundled |
| DevTools | 2.60.0 | bundled |
| Git | 2.45.1.windows.1 | pre-installed |
| Android Studio | installed at `C:\Program Files\Android\Android Studio` | pre-installed |
| Android SDK | `%LOCALAPPDATA%\Android\Sdk`; platforms 35, 36, 37.0; build-tools 36.0.0; cmdline-tools latest; platform-tools; NDK; CMake | pre-installed |
| Android Emulator | 37.1.11.0 | pre-installed |
| AVD | `Pixel_10_API_37` (Android 17 / API 37, x86_64) | pre-installed |
| Android licenses | all accepted | already |
| JDK used by Gradle | Android Studio JBR, OpenJDK 25.0.3 | pre-installed |
| JDK on PATH | Eclipse Temurin 21.0.11 LTS | pre-installed |
| Gradle | 9.3.1 (project wrapper; no global Gradle needed) | from template |
| Android Gradle Plugin / Kotlin | 9.1.0 / 2.4.0 | from template |
| Chrome | 159 (web prototype target) | pre-installed |
| VS Code | installed; extensions `dart-code.dart-code`, `dart-code.flutter` | pre-installed |

**Nothing was installed or reinstalled. No global configuration (PATH, env vars, global gitignore, Flutter SDK) was modified.**

### Flutter Doctor (`flutter doctor -v`, abridged)

```
[√] Flutter (Channel stable, 3.47.5, on Microsoft Windows [Version 10.0.26300.10248], locale en-US)
[√] Windows Version (Windows 11 or higher, 26H2, 2009)
[√] Android toolchain - develop for Android devices (Android SDK version 36.0.0)
    • Platform android-37.0, build-tools 36.0.0
    • Java version OpenJDK Runtime Environment (build 25.0.3+-15898627-b508.16)
    • All Android licenses accepted.
[√] Chrome - develop for the web
[√] Visual Studio - develop Windows apps (Build Tools 2022 17.14.37)
[√] Connected device (3 available)
[√] Network resources
• No issues found!
```

`flutter emulators` → `Pixel_10_API_37`. `flutter devices` (after launch) → `sdk gphone64 x86 64 • emulator-5554 • android-x64 • Android 17 (API 37)`.

## 4. Packages (resolved in `pubspec.lock`)

| Package | Constraint | Resolved | Purpose |
|---|---|---|---|
| flame | ^1.38.2 | 1.38.2 | game engine |
| flame_audio | ^2.12.2 | 2.12.2 (audioplayers 6.8.1) | music/SFX (no assets yet) |
| flutter_riverpod | ^3.5.0 | 3.5.0 | state management, DI |
| shared_preferences | ^2.5.6 | 2.5.6 | settings persistence |
| flame_test (dev) | ^2.3.1 | 2.3.1 | Flame component tests |
| integration_test (dev) | sdk | sdk | on-device tests |
| flutter_lints (dev) | ^6.0.0 | 6.0.0 | lint baseline |

All versions were the latest on pub.dev on 2026-12-12 and support Flutter ≥ 3.41 / Dart ≥ 3.11.
Removed: `cupertino_icons` (unused). Deferred: `go_router` (D-006), `hive_ce` (D-005), `mocktail` (fakes are enough so far).

## 5. Directory structure (tracked source)

```
SnapCircuit/                         (package: snap_circuit)
├── .github/workflows/ci.yml         CI: format, analyze, test, debug APK
├── .vscode/                         launch configs, settings, extensions
├── android/  ios/  web/             platform shells (display name + portrait lock set)
├── lib/
│   ├── main.dart                    composition root (portrait lock, DI overrides)
│   ├── app/app.dart                 MaterialApp + theme mode
│   ├── app/theme/app_theme.dart     provisional Light/Dark themes
│   ├── core/constants/app_constants.dart
│   ├── features/dev_smoke/smoke_test_screen.dart     Phase 0 only — delete in Phase 1
│   ├── features/settings/theme_mode_controller.dart  Riverpod Notifier, persisted
│   ├── game/engine/smoke_test_game.dart              Phase 0 only — Flame probe
│   └── services/storage/settings_storage.dart        interface + SharedPreferences impl
├── test/                            unit, widget, Flame tests + helpers (fakes, pumpFrames)
├── integration_test/app_smoke_test.dart
├── design-references/README.md      drop folder for GDD / video references
├── docs/                            ARCHITECTURE, DECISIONS, SETUP, PROJECT_STATUS, this report, images/
├── analysis_options.yaml  pubspec.yaml  pubspec.lock
├── README.md  AGENTS.md  CLAUDE.md
```

The full target layout (circuit/, levels/, board/, audio/, haptics/, assets/…) is in `docs/ARCHITECTURE.md` §3. Folders get created when they get real code, not as empty placeholders.

## 6. Architecture decisions (details in `docs/DECISIONS.md`)

- Circuit rules will be **pure Dart** (`lib/game/circuit/`, no Flutter/Flame imports). Flame renders immutable board state. Flutter owns screens and HUD.
- **Riverpod 3 without codegen.** Services are injected at the composition root through provider overrides and faked in tests.
- **SharedPreferences** behind `SettingsStorage`. The progression store will be chosen with the GDD.
- **Navigator**, not GoRouter, until deep links are needed.
- **Offline-first.** Ads, analytics, crash reporting, IAP and remote config are future interfaces with no-op defaults. No SDKs, IDs or keys yet.
- **Portrait-only** (Android manifest, iOS Info.plist, SystemChrome).
- **AGENTS.md is canonical.** CLAUDE.md imports it.

## 7. Static analysis

```
$ dart format --output=none --set-exit-if-changed .
Formatted 15 files (0 changed)
$ flutter analyze
No issues found!
```

The analyzer config is `flutter_lints` plus `strict-casts`, `strict-inference`, `strict-raw-types` and 19 extra rules.

## 8. Test results

```
$ flutter test --coverage
00:04 +19: All tests passed!
```

| Suite | Tests | Covers |
|---|---|---|
| `test/features/settings/theme_mode_controller_test.dart` | 6 | default, restore, invalid value, toggle both ways, persistence, failed write |
| `test/services/settings_storage_test.dart` | 3 | SharedPreferences read/write, provider must be overridden |
| `test/game/smoke_test_game_test.dart` | 5 | Flame load, tap → rotate + count, resize, recolour, transparent bg |
| `test/app/app_smoke_test.dart` | 5 | app init + render, theme switching + persistence, saved dark start, real pointer tap reaches Flame, off-target tap ignored |

**Line coverage:** 97/99 = **98.0 %** of instrumented `lib/` files. `main.dart` is exercised by the integration test instead.

**Integration test** (`flutter test integration_test -d emulator-5554`):

```
00:00 +0: app boots on device, renders Flame, handles input and theme
00:37 +1: All tests passed!
```

This test runs the real `main()`, the real SharedPreferences plugin, a real tap on the Flame surface, and a theme toggle with persistence check.

## 9. Android build and emulator verification

```
$ flutter build apk --debug
√ Built build\app\outputs\flutter-apk\app-debug.apk
```

- **APK:** `build/app/outputs/flutter-apk/app-debug.apk` (~240 MB; debug, all ABIs, unshrunk). First Gradle build took ~9 min; later builds take under 1 min.
- **Web:** `flutter build web` → `√ Built build\web`.

Manual run on `Pixel_10_API_37` (Android 17 / API 37), installed with `adb install` and launched from the launcher intent:

| Check | Result | Evidence |
|---|---|---|
| App starts, focused activity `com.snapcircuit.snap_circuit/.MainActivity` | ✅ | `dumpsys window` |
| Flutter UI renders (title, tagline, label) | ✅ | `docs/images/phase0/01_launch_light.png` |
| Flame surface renders (probe square, transparent bg) | ✅ | same |
| Input received (2 taps → "Flame taps: 2") | ✅ | `02_after_taps_dark.png` |
| Theme switch Light → Dark | ✅ | `02_after_taps_dark.png` |
| Dark persists after force-stop + relaunch | ✅ | `03_relaunch_dark_persisted.png` |
| No startup exceptions | ✅ | logcat: no Flutter exceptions or FATAL. Renderer: Impeller (OpenGLES) |

## 10. iOS readiness

- iOS project generated, bundle id `com.snapcircuit.snapCircuit`, display name `SNAP CIRCUIT`, portrait-only (iPad: portrait + upside-down, `UIRequiresFullScreen`).
- All dependencies support iOS (flame_audio → audioplayers_darwin; shared_preferences_foundation).
- **Not compiled, not run.** Outstanding: a Mac with Xcode and the iOS simulator runtime, `flutter build ios --simulator`, the integration test on a simulator, an Apple Developer Program account, signing team, final bundle id, and App Store Connect setup. Steps are in `docs/SETUP.md` §7, including an optional macOS CI job.

## 11. Remaining blockers and decisions for the owner

**Blockers:** none for Android development. iOS verification is blocked only on macOS hardware.

**Please confirm:**
1. **Application identifier.** Android `com.snapcircuit.snap_circuit` and iOS `com.snapcircuit.snapCircuit` are provisional and differ. Pick one final reverse-DNS id, ideally for a domain you control, before any store upload.
2. **Flutter upgrade.** 3.50.3 was released 2026-12-10. I kept the working 3.47.5 because the SDK is machine-wide. Upgrade now, or wait for a later patch?
3. **Progression storage:** SharedPreferences (JSON document) or Hive CE. I recommend deciding when the GDD defines the save data.
4. **Git:** the repo is initialised with nothing committed. Should I make the initial commit? Which remote host, if any?
5. **Reference videos:** Git LFS or kept outside the repo?

**Caveats:** CI workflow is untested until pushed. Android 16+ ignores the portrait lock on large screens. `adb`/`emulator` are not on PATH (optional).

## 12. Commands to run locally

```powershell
cd C:\Users\codex\Desktop\ElevateUrBox\SnapCircuit
flutter pub get --enforce-lockfile
flutter emulators --launch Pixel_10_API_37
flutter run -d emulator-5554

# quality gates
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter test integration_test -d emulator-5554
flutter build apk --debug
```

---

Phase 0 is complete. **Phase 1 has not been started.** It waits for the Game Design Document, gameplay references and the development master prompt.
