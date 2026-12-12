# SNAP CIRCUIT — Architecture

Status: **Phases 0–2 (2026-12-12). Gameplay rules: GAME_DESIGN_DOCUMENT; technical design: TECHNICAL_DESIGN_DOCUMENT.** This describes the target module boundaries.
Only the parts marked *exists* are in the repository today. Folders are created
when they get real code, never as empty placeholders.

## 1. Guiding principles

1. **Rules in pure Dart, pixels in Flame, chrome in Flutter.** Puzzle rules are
   deterministic, synchronous and testable without a renderer.
2. **Offline-first.** Every gameplay feature works with no network. Future
   online services are optional add-ons behind interfaces.
3. **Interfaces at side-effect boundaries** (storage, audio, haptics, ads,
   analytics, IAP), wired once at the composition root and faked in tests.
4. **Simple until proven otherwise.** No code generation, no use-case layer,
   no repository-per-entity until real complexity requires it.

## 2. Layers and dependency direction

```
            ┌──────────────────────────────────────────────┐
            │  lib/main.dart  (composition root)           │
            │  ProviderScope overrides → concrete services │
            └───────────────┬──────────────────────────────┘
                            │
   ┌────────────────────────▼────────────────────────┐
   │ lib/app/        MaterialApp, theme, navigation  │
   │ lib/features/   screens + Riverpod controllers  │──┐
   └───────┬─────────────────────────┬───────────────┘  │
           │ hosts GameWidget        │ uses interfaces   │
   ┌───────▼──────────────┐   ┌──────▼────────────────┐  │
   │ lib/game/ (Flame)    │   │ lib/services/         │  │
   │  engine/ board/      │   │  storage/ audio/      │  │
   │  components/ effects/│   │  haptics/ (future:    │  │
   └───────┬──────────────┘   │  ads/ analytics/ iap/)│  │
           │ reads/commands   └───────────────────────┘  │
   ┌───────▼──────────────────────────────────────────┐  │
   │ lib/game/circuit/ + lib/game/levels/  PURE DART  │◄─┘
   │ no flutter, no flame imports                      │
   └──────────────────────────────────────────────────┘
```

Arrows point toward dependencies. Nothing depends upward. `circuit/` depends on
nothing inside the app.

## 3. Module map

| Path | Responsibility | Status |
|---|---|---|
| `lib/main.dart` | Platform setup (portrait lock), create concrete services, `ProviderScope` overrides | *exists* |
| `lib/app/app.dart` | `MaterialApp`, theme mode wiring, root route | *exists* |
| `lib/app/theme/` | Design tokens (`tokens/palette.dart`, `tokens/dimensions.dart`), `SnapColors` ThemeExtension, `AppTypography`, Light/Dark `ThemeData` (docs/DESIGN_SYSTEM.md) | *exists* |
| `lib/app/licenses.dart` | Registers bundled font licences (OFL) | *exists* |
| `lib/app/navigation/` | Route table once there is more than one screen | Phase 1+ |
| `lib/core/constants/` | App-wide constants: display name, tagline, developer, website, attribution | *exists* |
| `lib/core/config/` | Build-time flags via `--dart-define` (never secrets) | when needed |
| `lib/game/engine/` | `FlameGame` subclasses, camera/viewport, game loop glue | *exists* (smoke test only) |
| `lib/game/circuit/` | **Pure Dart** tile model, rotation, connectivity, power propagation (graph traversal), channels, win detection (TDD §2) | *exists* (Phase 2) |
| `lib/game/levels/` | **Pure Dart** level schema, JSON parsing + validation, solver/verifier | Phase 1 |
| `lib/game/generation/` | **Pure Dart** seeded puzzle generator (same seed → same puzzle); every output verified solvable by the solver | per GDD |
| `lib/game/state/` | **Pure Dart** game session state machine (moves, outcome, undo history) | Phase 1 |
| `lib/game/boosters/` | **Pure Dart** booster *behaviours* (hammer, hint, undo, shuffle, free turn) as functions over board state; availability/costs come from economy config | per GDD |
| `lib/game/economy/` | **Pure Dart** economy and progression *definitions* (data: lives, regen, prices, rewards, star thresholds), versioned and loaded from config, never hardcoded in features | per GDD |
| `lib/game/board/` | Flame components that lay out and render a board from circuit state | Phase 1 |
| `lib/game/components/` | Individual Flame tile/destination components | Phase 1 |
| `lib/game/effects/` | Particles, glow, ignite animations | Phase 2+ |
| `lib/features/<name>/` | One folder per feature: screen widgets + controller (`Notifier`) | per phase |
| `lib/features/dev_smoke/` | Phase 0 smoke screen. **Replaced in Phases 5–6** | *exists* |
| `lib/features/settings/` | Theme mode (now); audio/haptics toggles later | *exists* |
| `lib/services/storage/` | `SettingsStorage` interface + SharedPreferences impl | *exists* |
| `lib/services/audio/` | `AudioService` interface over `flame_audio` | Phase 1/2 |
| `lib/services/haptics/` | `HapticsService` interface over Flutter `HapticFeedback` | Phase 1/2 |
| `lib/services/analytics/`, `lib/services/ads/`, `lib/services/purchases/` | Interfaces with no-op defaults (§7) | when approved |
| `lib/features/progression/` | Level map, stars, device collection, persistence via `ProgressRepository` | per GDD |
| `lib/shared/` | Widgets/models genuinely shared by ≥ 2 features | when needed |
| `assets/levels/` | Level JSON files (bundled, offline) | Phase 1 |
| `assets/fonts/` | Space Grotesk 400/700, Barlow Condensed 700 + OFL licences | *exists* |
| `assets/branding/derivatives/` | Faithful SVG derivatives of the approved logo (not yet declared as Flutter assets) | *exists* |
| `assets/{images,sprites,audio}/` | Original art/audio (docs/ASSET_INVENTORY.md §7–8) | later |
| `scripts/branding/` | Reproducible app-icon generation | *exists* |

## 4. Game logic ↔ rendering contract

```
 input (tap on tile)                      pure Dart
 Flame component ── TileTapped(x,y) ──► CircuitBoard.rotate(x,y)
                                             │ returns new immutable BoardState
                                             ▼
                          PowerSolver.evaluate(state) → PoweredSet, isSolved
                                             │
 Flame components ◄── re-render from state ──┘
 Flutter HUD (moves, lives) ◄── Riverpod controller exposes state
```

- `BoardState` is immutable; each move produces a new state. This gives free
  undo (a booster), replay and deterministic tests.
- Flame components never compute connectivity. They animate between states.
- The gameplay controller (Riverpod `Notifier`) owns the current `BoardState`,
  move count and outcome. Both the Flame game and the Flutter HUD read from it.
- Level files are validated on load. A level ships only if the solver proves it
  is solvable within its move limit (enforced by a unit test over all levels).

## 5. State management strategy

- **Riverpod 3, no code generation.** `Provider` for services, `Notifier` for
  mutable app state, `FutureProvider` for async loads.
- Global app state (theme, settings, progression, wallet/lives) lives in
  Riverpod. Per-frame game state (animation progress, particles) stays inside
  Flame components and is never pushed into Riverpod.
- The Flame game receives what it needs through its constructor and callbacks,
  or reads providers via the hosting widget. Flame components do not import
  Riverpod.

## 6. Persistence strategy

| Data | Store | Notes |
|---|---|---|
| Settings (theme, sound, music, haptics) | SharedPreferences via `SettingsStorage` | *exists* |
| Progression (unlocked level, stars, coins, lives, booster inventory, lives-refill timestamp) | Decided in Phase 1 (D-005): one versioned JSON document behind a `ProgressRepository` interface, stored in SharedPreferences or Hive CE | Phase 1 |
| Level definitions | Bundled JSON assets (read-only) | Phase 1 |

All persisted documents carry a `schemaVersion` and a migration function. Saves
are written atomically (whole document) to avoid partial-progress corruption.
Lives-refill timers use wall-clock timestamps and must tolerate clock changes.

## 7. Future integration boundaries (not active)

Each future service is a feature-facing **interface** with a no-op default
implementation, so the game runs fully without it:

| Interface (future) | Real implementation (future) | Default |
|---|---|---|
| `AdsService` (`showRewarded`, `showInterstitial`) | `google_mobile_ads` | no-op / reward denied |
| `AnalyticsService` (`logEvent`) | `firebase_analytics` (with consent) | no-op |
| `CrashReporter` | `firebase_crashlytics` | `debugPrint` |
| `PurchaseService` | `in_app_purchase` | purchases unavailable |
| `RemoteConfigService` | Firebase Remote Config | bundled defaults |

Rules: no SDK is added until its phase is approved. No IDs or keys in source;
supply them per flavor via `--dart-define-from-file` with files excluded from
Git. User consent (GDPR/UMP, ATT on iOS) must happen before ads or analytics
initialise.

## 8. Testing strategy

| Layer | Tooling | Location |
|---|---|---|
| Pure Dart circuit/levels | `flutter_test` (`test`) | `test/game/circuit/`, `test/game/levels/` |
| Controllers | `ProviderContainer` + fakes | `test/features/` |
| Flame components | `flame_test` (`testWithGame`) | `test/game/` |
| Widgets/screens | `testWidgets` + `pumpFrames` helper | `test/app/`, `test/features/` |
| On-device flows | `integration_test` | `integration_test/` |
