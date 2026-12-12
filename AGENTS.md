# SNAP CIRCUIT — Instructions for AI Coding Agents

> Canonical project instructions for **all** coding agents (OpenAI Codex,
> Claude Code, others). `CLAUDE.md` imports this file, so there is exactly one
> source of truth. Update this file, not a copy.

## 1. Current phase — read first

**Phase 0 (environment & foundation) is complete and approved (2026-12-12).
Gameplay development has NOT started. Wait for the Master Development Prompt.**

- Do **not** implement gameplay, levels, boosters, lives, coins, menus,
  production art, monetization or analytics until the project owner explicitly
  approves the next phase and supplies the Game Design Document.
- The only screen is `lib/features/dev_smoke/` + `lib/game/engine/smoke_test_game.dart`:
  a throwaway environment check. It will be deleted in Phase 1.
- Track phase status in `docs/PROJECT_STATUS.md`. Record decisions in
  `docs/DECISIONS.md`.
- Visual references: `docs/DESIGN_REFERENCES.md` (inventory of
  `design-references/`). They were captured from a **Unity** prototype and are
  **visual references only**. Do not port Unity code or assets. Never modify,
  move or delete files in `design-references/`.

## 2. Product

Original cross-platform mobile puzzle game. Tagline **ROTATE. CONNECT. IGNITE.**
Players rotate circuit tiles (4-direction connections: straight, corner,
branch, advanced) to power electrical destinations. Planned systems: progressive
board sizes, limited moves, 5 lives, coins, 5 boosters, level progression,
Light/Dark mode, music + SFX, haptics. **Offline-first, portrait-only.**

All content must be original. Never copy assets, names, levels or UI from
existing games.

## 3. Stack

| Concern | Choice |
|---|---|
| SDK | Flutter 3.47.5 stable / Dart 3.13.4 (pinned in CI) |
| Engine | `flame` ^1.38, `flame_audio` ^2.12 |
| State | `flutter_riverpod` ^3.5 — plain `Notifier`/`Provider`, **no code generation** |
| Navigation | Flutter `Navigator` (GoRouter deferred, see D-006) |
| Settings storage | `shared_preferences` behind `SettingsStorage` interface |
| Progression storage | Deferred until the GDD is provided (D-005) |
| Tests | `flutter_test`, `flame_test`, `integration_test` |
| Lints | `flutter_lints` + stricter rules in `analysis_options.yaml` |

Do not add packages without a present, concrete requirement. Record each new
dependency in `docs/DECISIONS.md`.

## 4. Architecture rules

See `docs/ARCHITECTURE.md` for detail.

- `lib/game/circuit/` (future) is **pure Dart**: no `package:flutter`, no
  `package:flame`. Deterministic and unit-testable. Rendering reads its state;
  it never owns rules.
- Flame (`lib/game/`) renders and forwards input. Flutter (`lib/features/`,
  `lib/app/`) owns screens, overlays, settings.
- Features depend on **interfaces** in `lib/services/` (storage, audio,
  haptics, future ads/analytics/IAP), wired at the composition root
  (`lib/main.dart`) via Riverpod overrides. Tests substitute fakes.
- Do not create empty folders or placeholder classes "for later".
- Use `package:snap_circuit/...` imports inside `lib/`.

## 5. Commands

```bash
flutter pub get
dart format .                                   # format
dart format --output=none --set-exit-if-changed .  # CI format check
flutter analyze                                 # must report "No issues found!"
flutter test                                    # unit + widget tests
flutter test --coverage                         # with coverage (lcov)
flutter test integration_test -d <device-id>    # on emulator/device
flutter run -d <device-id>                      # run app
flutter build apk --debug                       # Android debug APK
flutter emulators --launch Pixel_10_API_37      # local emulator (dev machine)
```

## 6. Definition of done (every change)

1. `dart format --output=none --set-exit-if-changed .` passes.
2. `flutter analyze` reports no issues (infos included).
3. `flutter test` passes. New logic ships with tests; pure-Dart circuit logic
   targets ≥ 90 % line coverage, everything else ≥ 80 %.
4. No `print`; use `debugPrint` only for non-fatal diagnostics.
5. `docs/PROJECT_STATUS.md` updated if scope or status changed.

## 7. Coding standards

- Immutable state: `final` fields, `const` constructors, `copyWith` for updates.
- Exhaustive `switch` on sealed types; no bare `catch (e)` — catch specific types.
- `await` every Future or wrap in `unawaited()` deliberately.
- Avoid `!` and `late` unless the invariant is guaranteed and obvious.
- Files `snake_case.dart`; classes `PascalCase`; one public concept per file;
  files < 400 lines.
- Flame tests: never use `pumpAndSettle` while a `GameWidget` is mounted (the
  game loop never settles). Use `pumpFrames` from `test/helpers/pump_app.dart`.

## 8. Security & privacy constraints

- No credentials, API keys, ad unit IDs or Firebase config in source or Git.
- No network calls, telemetry, analytics or user-data collection.
- No ads, IAP, Firebase, backend or cloud services until explicitly approved.
  The architecture leaves interfaces for them (ARCHITECTURE §6).
- No new Android permissions or iOS usage descriptions without approval.
- No remote repository creation, pushes, or store submissions without approval.
- Never commit large media or archives (`*.mp4`, `*.mov`, `*.zip`, …) from
  `design-references/`. They are gitignored and stay local (D-015).

## 9. Identifiers

- Application id (Android `applicationId` + `namespace`, iOS bundle id):
  **`com.elevateurbox.snapcircuit`**. Confirmed by the owner (D-014). Do not change it.
- Dart package name stays `snap_circuit` (imports: `package:snap_circuit/...`).
- Display name: `SNAP CIRCUIT`.

## 10. Platform notes

- Development host is Windows 11: Android + Web only. iOS builds require macOS
  + Xcode — see `docs/SETUP.md` §6. Never claim iOS verification from Windows.
- Web exists only for internal prototyping. Do not add web-only code paths to
  gameplay.
- Portrait lock: `AndroidManifest.xml`, `ios/Runner/Info.plist`, and
  `SystemChrome` in `main.dart`. Android 16+ ignores orientation locks on
  large screens (≥ 600 dp); layouts must tolerate that.
