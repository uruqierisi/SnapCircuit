# SNAP CIRCUIT — Project Status

_Last updated: 2026-12-12_

## Current phase

**Phase 0 — Environment & Foundation: COMPLETE and APPROVED by the owner (2026-12-12).**
iOS build verification is still pending (needs macOS).

**Next: gameplay development. NOT STARTED.** Waiting for the comprehensive
**Master Development Prompt** and the Game Design Document. No gameplay code may
be written before then.

## Post-approval changes (2026-12-12)

- [x] Application id set to **`com.elevateurbox.snapcircuit`** on Android (applicationId, namespace, Kotlin package) and iOS (bundle id; RunnerTests `.RunnerTests`). D-014.
- [x] Flutter 3.47.5 / Dart 3.13.4 kept. Shared SDK not upgraded. D-002.
- [x] SharedPreferences kept for settings. Gameplay persistence deferred until the GDD. D-005.
- [x] Large reference media and archives gitignored and preserved locally. D-015.
- [x] `design-references/` inventoried read-only → `docs/DESIGN_REFERENCES.md`.
- [x] Unity-labelled references declared visual-only. D-016.
- [x] Format, analysis, unit/widget tests, integration test and APK re-run after the id change (results below).
- [x] Initial local Git commit created. No remote. D-017.

## Phase 0 deliverables (unchanged)

Flutter + Flame project (Android, iOS, Web-prototype), portrait-only, display
name SNAP CIRCUIT. Riverpod + SharedPreferences settings. Smoke-test screen
(Flame probe + persisted Light/Dark toggle). 19 unit/widget/Flame tests + 1
integration test. CI workflow (prepared, not yet run). AGENTS.md / CLAUDE.md.
Architecture, setup and decision docs. Details: `docs/PHASE_0_REPORT.md`.

## Latest validation (after the application id change)

| Check | Result |
|---|---|
| `flutter pub get --enforce-lockfile` | ✅ |
| `dart format --output=none --set-exit-if-changed .` | ✅ 0 files changed |
| `flutter analyze` | ✅ No issues found |
| `flutter test` | ✅ 19/19 passed |
| `flutter clean` + `flutter build apk --debug` | ✅ built |
| APK badging (`aapt`) | ✅ `package: com.elevateurbox.snapcircuit`, label `SNAP CIRCUIT`, activity `com.elevateurbox.snapcircuit.MainActivity` |
| `flutter test integration_test -d emulator-5554` (Android 17 / API 37) | ✅ 1/1 passed |
| Manual launch on emulator | ✅ focused `com.elevateurbox.snapcircuit/.MainActivity`, Flame renders, tap registered, no Flutter exceptions in logcat |
| iOS build | ⏳ pending (macOS required) |

## Verified environment

Windows 11 Pro 26H2 · Flutter 3.47.5 / Dart 3.13.4 · Android SDK (platform 37.0,
build-tools 36.0.0) · Emulator 37.1.11 · AVD `Pixel_10_API_37` · Gradle 9.3.1 /
AGP 9.1.0 / Kotlin 2.4.0 · JBR 25 (Gradle) / Temurin 21 · Git 2.45.1 · VS Code + Dart/Flutter.

## Design references available

17 V5 screenshots (1080 × 1920; menu, level map L/D, gameplay L/D, settings L/D,
defeat, heart loss, retry, 5 boosters, advanced 7 × 7, victory), 1 gameplay
video (125 s, 1080 × 1920 @ 60 fps, local only), and a design-system note
(fonts, palette, radii). No ZIP archives found. See `docs/DESIGN_REFERENCES.md`.

## Unresolved issues / caveats

| # | Issue | Action |
|---|---|---|
| U-1 | iOS not built or verified | Run `docs/SETUP.md` §7 on a Mac |
| U-2 | CI workflow never executed (no remote, by decision) | Verify if/when a remote is approved |
| U-3 | Android 16+ ignores the portrait lock on ≥ 600 dp screens | Make gameplay layouts adaptive |
| U-4 | `adb`/`emulator` not on PATH | Optional (`docs/SETUP.md` §1) |
| U-5 | Global gitignore excludes `CLAUDE.md` | Handled by `!CLAUDE.md` in the project `.gitignore` |
| U-6 | Gameplay video absent from fresh clones (D-015) | Share out of band |

## Pending decisions (owner)

1. Structured gameplay persistence: SharedPreferences JSON vs Hive CE. Decide with the GDD (D-005).
2. Design-reference questions Q-1 … Q-5 in `docs/DESIGN_REFERENCES.md` §5 (fonts/palette adoption, logo art, unlimited Undo/Shuffle, device art, audio sources).
3. Remote repository: none until explicitly approved (D-017).

## Next step

Wait for the Master Development Prompt. Once it arrives, expected first work
(subject to that prompt): the pure-Dart circuit engine and level
schema/validator, test-first. Then a Flame board renderer that replaces `dev_smoke`.
