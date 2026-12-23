# SNAP CIRCUIT — Instructions for AI Coding Agents

> Canonical project instructions for **all** coding agents (OpenAI Codex,
> Claude Code, others). `CLAUDE.md` imports this file, so there is exactly one
> source of truth. Update this file, not a copy.

## 1. Current phase — read first

**Gameplay development is authorised** under the owner's Master Development
Prompt (GDD v1.0, D-032). Work phase by phase per `docs/DEVELOPMENT_ROADMAP.md`.
Current status is in `docs/PROJECT_STATUS.md`.

- **Rules source of truth:** `docs/GAME_DESIGN_DOCUMENT.md` (gameplay, economy,
  boosters, lives, dailies, ads). Technical design:
  `docs/TECHNICAL_DESIGN_DOCUMENT.md`. Tests: `docs/TEST_STRATEGY.md`.
- Balancing numbers are **provisional defaults**. They live only in versioned
  config (`EconomyConfig`, level data), never in widgets or engine code.
- **Commit policy:** standing authorisation (D-036): commit each validated
  phase (several logical commits allowed) once format, analyze and tests pass, the diff
  is reviewed, docs and status are updated, and nothing forbidden is staged.
  Conventional message, no AI trailers. Never push, add a remote, rewrite history,
  publish, or spend money.
- Ask the owner only about money, paid services, credentials, publishing,
  business-model, core-gameplay or branding changes, legal/privacy, or
  irreversible actions (GDD §48). Decide minor reversible details yourself and
  record them in `docs/DECISIONS.md`.
- The app opens on the Signature splash, then the main menu (Phase 5.5, D-055):
  map, devices, settings and `SigGameplayScreen`, all bound to the real save.
  `lib/design_lab/` is an internal dev tool (`flutter run -t
  lib/design_lab/main.dart`); never expose lab or preview UI in production.
  Device tests (`integration_test/phase5_5_*`) use an isolated profile
  (`integration_test/support/prod_support.dart`) and never touch the real
  save. On-device evidence: `flutter drive -P snapTestId=true
  --keep-app-running --driver=test_driver/integration_test.dart
  --target=integration_test/<test>.dart` writes to `build/evidence/`
  (gitignored). **Both flags are mandatory on a personal phone:** the
  first installs as `com.elevateurbox.snapcircuit.test`, and without the
  second `flutter drive` uninstalls the base app (and its save) afterwards
  (D-057).
- Phases 6–15 run autonomously under D-056; progress and resume point:
  `docs/AUTONOMOUS_DEVELOPMENT_PROGRESS.md`.
- Visual references: `docs/DESIGN_REFERENCES.md` (inventory of
  `design-references/`). They were captured from a **Unity** prototype and are
  **visual references only**. Do not port Unity code or assets. Never modify,
  move or delete files in `design-references/`.

## 2. Product

**SNAP CIRCUIT** by **ElevateUrBox** (https://elevateurbox.com). Premium
electrical circuit puzzle game for teens 13+ and adults. Original cross-platform
mobile puzzle game. Tagline **ROTATE. CONNECT. IGNITE.**
Players rotate circuit tiles (4-direction connections: straight, corner,
branch, advanced) to power electrical destinations. Planned systems: progressive
board sizes, limited moves, 5 lives, coins, 5 boosters, level progression,
Light/Dark mode, music + SFX, haptics. **Internet required to play (owner
decision D-067); portrait-only.** Lives still regenerate offline.

All content must be original. Never copy assets, names, levels or UI from
existing games.

### Brand and design rules (mandatory)

- Approved brand package: `design-references/branding/`. **Never modify,
  redraw, recolour or regenerate the logo.** Use the variant table in
  `docs/BRAND_GUIDELINES.md` §3. For dark surfaces use the derivatives in
  `assets/branding/derivatives/`.
- Attribution **"Created by elevateurbox.com"** (`AppConstants.attribution`,
  exact text) appears in the studio intro at launch (not on the Home hub,
  owner update D-060), Settings → About (link to
  `AppConstants.developerUrl`) and credits. Never over gameplay and never
  attached to the logo.
- **Design tokens only:** colours from `context.snapColors` / `Theme`, spacing
  `Space`, radii `Radii`, durations `Motion`, fonts `FontFamilies` /
  `AppTypography` (`lib/app/theme/`). No hex literals, magic radii or durations
  elsewhere. Spec: `docs/DESIGN_SYSTEM.md`.
- Light, Dark and System themes get equal design attention. Contrast meets WCAG AA
  (tests enforce it). Honour reduced motion (`Motion.resolve`).
- App icons are generated from the owner-approved Concept A artwork
  (`design-references/app-icon-v2/`, D-060). Never hand-edit them; run
  `python scripts/branding/generate_app_icons.py`.
- Assets: originals or licensed only, each recorded in `docs/ASSET_INVENTORY.md`.

## 3. Stack

| Concern | Choice |
|---|---|
| SDK | Flutter 3.47.5 stable / Dart 3.13.4 (pinned in CI) |
| Engine | `flame` ^1.38, `flame_audio` ^2.12 |
| State | `flutter_riverpod` ^3.5 — plain `Notifier`/`Provider`, **no code generation** |
| Navigation | Flutter `Navigator` (GoRouter deferred, see D-006) |
| Settings storage | `shared_preferences` behind `SettingsStorage` interface |
| Progression storage | One atomic, versioned JSON save file via `path_provider` (D-041) |
| Fonts | Space Grotesk 400/700, Barlow Condensed 700, bundled (OFL, D-021) |
| Theming | `SnapColors` ThemeExtension + tokens (D-022) |
| Tests | `flutter_test`, `flame_test`, `integration_test` |
| Lints | `flutter_lints` + stricter rules in `analysis_options.yaml` |

Do not add packages without a present, concrete requirement. Record each new
dependency in `docs/DECISIONS.md`.

## 4. Architecture rules

See `docs/ARCHITECTURE.md` for detail.

- `lib/game/circuit/` (Phase 2), `solver`, `levels`, `generation`, `boosters`
  (Phase 3), `state`, `economy`, `progression`, `save` (Phase 4) **exist** and
  are
  **pure Dart**: no `package:flutter`, `package:flame` or `dart:ui`
  (`test/architecture/pure_dart_modules_test.dart`; add new pure modules to its
  list). They are deterministic, so inject clocks and RNG. Rendering reads `CircuitAnalysis`;
  it never computes connectivity or owns rules.
- Flame (`lib/game/`) renders and forwards input. Flutter (`lib/features/`,
  `lib/app/`) owns screens, overlays, settings.
- Features depend on **interfaces** in `lib/services/` (storage, audio,
  haptics, future ads/analytics/IAP), wired at the composition root
  (`lib/main.dart`) via Riverpod overrides. Tests substitute fakes.
- Do not create empty folders or placeholder classes "for later".
- Use `package:snap_circuit/...` imports inside `lib/`.
- Separate modules for: puzzle engine, circuit connectivity, level
  definitions/generation (seeded, deterministic), game state, progression,
  economy and booster rules (data-driven), persistence, rendering, animation,
  audio, haptics, UI, theme, analytics, monetization (ARCHITECTURE §3).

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

Campaign data: never hand-edit `assets/levels/campaign_v1.json`. Change
`tool/campaign/campaign_spec.dart`, then run `dart run tool/generate_campaign.dart`
and `dart run tool/validate_campaign.dart --report docs/CAMPAIGN_VALIDATION_REPORT.md`.
`dart run tool/generate_campaign.dart --check` verifies reproducibility.

## 6. Definition of done (every change)

1. `dart format --output=none --set-exit-if-changed .` passes.
2. `flutter analyze` reports no issues (infos included).
3. `flutter test` passes. New logic ships with tests; pure-Dart circuit logic
   targets ≥ 90 % line coverage, everything else ≥ 80 %.
4. No `print`; use `debugPrint` only for non-fatal diagnostics.
5. `docs/PROJECT_STATUS.md` updated if scope or status changed.
6. No hardcoded design values outside `lib/app/theme/`. No new asset without an
   `ASSET_INVENTORY.md` entry.
7. No Co-Authored-By/AI trailers in commits. Commit only after owner approval.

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
- No network calls, telemetry, analytics or user-data collection, except the
  anonymous internet reachability probe required by D-067.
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
- Name under the app icon (iOS and Android): `Snap Circuit`. In-game branding,
  the logo and marketing: `SNAP CIRCUIT` in capitals (D-102). Developer:
  `ElevateUrBox`.

## 10. Platform notes

- Development host is Windows 11: Android + Web only. iOS builds require macOS
  + Xcode — see `docs/SETUP.md` §7. Never claim iOS verification from Windows.
- Web exists only for internal prototyping. Do not add web-only code paths to
  gameplay.
- Portrait lock: `AndroidManifest.xml`, `ios/Runner/Info.plist`, and
  `SystemChrome` in `main.dart`. Android 16+ ignores orientation locks on
  large screens (≥ 600 dp); layouts must tolerate that.
