# SNAP CIRCUIT — Architecture

Status: **Phases 0–2 (2026-12-12). Gameplay rules: GAME_DESIGN_DOCUMENT; technical design: TECHNICAL_DESIGN_DOCUMENT.** This describes the target module boundaries.
Only the parts marked *exists* are in the repository today. Folders are created
when they get real code, never as empty placeholders.

## 1. Guiding principles

1. **Rules in pure Dart, pixels in Flame, chrome in Flutter.** Puzzle rules are
   deterministic, synchronous and testable without a renderer.
2. **Internet required to play (owner decision D-067).** Levels, retries,
   the daily challenge and events need a verified internet connection
   (`InternetReachability`, `ConnectivityController`). Everything else is
   still local: saves, lives regeneration, rules. Online services remain
   add-ons behind interfaces.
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
   │ lib/game/ circuit solver levels generation PURE  │◄─┘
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
| `lib/game/circuit/` | **Pure Dart** tile model, rotation, connectivity, power propagation (graph traversal), channels, win detection (TDD §2) | *exists* (Phase 2) |
| `lib/game/solver/` | **Pure Dart** exact branch-and-bound solver, rotation cost (TDD §3, D-039); `WitnessPlanner` revalidates stored solutions (D-047) | *exists* (Phases 3, 5) |
| `lib/game/levels/` | **Pure Dart** level schema v1, strict codec, validator, campaign loader, budget/star policy, difficulty metrics (D-038, D-040) | *exists* (Phase 3) |
| `lib/game/generation/` | **Pure Dart** seeded generator (mulberry32 `SeededRandom`), duplicate signatures; every output re-solved | *exists* (Phase 3) |
| `lib/game/state/` | **Pure Dart** `GameSession` attempt state machine: rotation rules, moves, undo history with barriers, Free Turn, pause, recovery, leave (TDD §4, D-042) | *exists* (Phase 4) |
| `lib/game/boosters/` | **Pure Dart** booster *behaviours* (hammer, hint, undo, shuffle, free turn) as functions over board state; availability/costs come from economy config | `BoosterType` ids exist; behaviour Phase 7 |
| `lib/game/economy/` | **Pure Dart** `EconomyConfig` (all GDD prices, rewards, unlocks), `Wallet` (exactly-once ledger), `LivesState` (offline regeneration) | *exists* (Phase 4) |
| `lib/game/progression/` | **Pure Dart** `ProgressState` (stars, unlocks, attempt ids) and the `PlayerState` aggregate that settles attempts exactly once (D-043); read-only `ProgressView`, `DeviceRoster`, `CampaignSectors` for the menu, map and collection (D-055) | *exists* (Phases 4, 5.5) |
| `lib/game/save/` | **Pure Dart** save document v1 codec and migration chain (TDD §7) | *exists* (Phase 4) |
| `lib/game/board/` | Signature Flame renderer `SigBoardGame` behind the `BoardScene` interface (production `PuzzleScene` reads the real `GameSession`/`CircuitAnalysis` only; the lab uses `LabScene`), painters, device art, pulses, effects, `BoardLayout` (D-055). The Phase 5.1 renderer is retired | *exists* (Phase 5.5) |
| `lib/game/effects/` | Particles, glow, ignite animations | Phase 2+ |
| `lib/features/<name>/` | One folder per feature: screen widgets + controller (`Notifier`) | per phase |
| `lib/features/settings/` | Theme mode, persisted `GamePreferences` (sound, haptics, reduced motion), `feedbackProvider`, Signature settings screen | *exists* (Phase 5.5) |
| `lib/services/storage/` | `SettingsStorage` (SharedPreferences); `SaveStore` + `FileSaveStore` (atomic file writes) and `SaveRepository` (backup fallback, quarantine) (D-041) | *exists* |
| `lib/services/content/` | `CampaignLoader`: bundled campaign parsed and validated off the UI isolate | *exists* (Phase 4) |
| `lib/features/gameplay/` | `PlayerController` (Riverpod `AsyncNotifier`): loads the save, serialises commits, write-behind rotations (D-045); `SigGameplayScreen` with the `SigGameplayFlow` and `SigGameplayResults` mixins (settle on win, retry, pause, leave) | *exists* (Phases 4, 5.5) |
| `lib/services/audio/` | `SigFeedback` interface: `SigFeedbackLive` (flame_audio, retrigger gaps, six-voice cap, `HapticFeedback`) overridden in `main.dart`; `SigFeedbackSilent` default for tests | *exists* (Phase 5.5) |
| `lib/services/analytics/`, `lib/services/ads/`, `lib/services/purchases/` | Interfaces with no-op defaults (§7) | when approved |
| `lib/features/menu/`, `lib/features/progression/` | Splash, main menu; power-network map, device collection and detail, bound to `ProgressView` | *exists* (Phase 5.5) |
| `lib/shared/signature/` | Signature HUD, moves gauge, boosters, victory, failure, panels, result lift, `SigPlayLayout` | *exists* (Phase 5.5) |
| `lib/app/shell/` | `SigNavigation` (unlock-checked play, map, devices, settings) and progress providers | *exists* (Phase 5.5) |
| `lib/design_lab/` | Internal design tool (`-t lib/design_lab/main.dart`); renders production presentation with preview data, never player data or storage (test-enforced) | *exists* (dev only) |
| `assets/levels/` | `campaign_v1.json`, generated by `tool/generate_campaign.dart`, never hand-edited | *exists* (Phase 3) |
| `tool/` | Campaign generation and validation commands (`tool/campaign/` spec and builder) | *exists* (Phase 3) |
| `assets/fonts/` | Space Grotesk 400/700, Barlow Condensed 700 + OFL licences | *exists* |
| `assets/branding/derivatives/` | Faithful SVG derivatives of the approved logo (not yet declared as Flutter assets) | *exists* |
| `assets/branding/logo/`, `assets/audio/sfx/` | Approved logo copies; 17 original synthesised sounds (`tool/audio/generate_sfx.py`) | *exists* (Phase 5.5) |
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
- Level files are validated on load (`Campaign.parse` runs `LevelValidator`). A level
  ships only with a verified witness whose cost fits its move budget. Every level is
  also re-solved by `tool/validate_campaign.dart` and `campaign_asset_test.dart`.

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
| Player (progress, stars, coins, applied transaction ids, lives and regeneration anchor, active attempt) | One versioned JSON document (`save.json`) in the app-support directory, written atomically with a `.bak` of the previous save (D-041) | *exists* (Phase 4) |
| Level definitions | Bundled `assets/levels/campaign_v1.json` (read-only, validated on load) | *exists* (Phase 3) |
| Levels 101–10,000 | Bundled 100-level segments `assets/levels/campaign/seg_NNN.json` behind `campaign_index.json`; loaded lazily by `CampaignController.ensure` (segment 1 plus at most 4 cached, active and unlocked pinned); each validated on load (D-070) | *exists* (Phase 16) |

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

## 7.1 Phase 17 modules (D-072)

| Concern | Pure Dart (rules) | Flutter (UI) |
|---|---|---|
| Device roster, unlocks, board variants | `game/progression/device_roster.dart`, `device_unlocks.dart`; `BoardScene.modelOf` | `game/board/sig_device_expansion_*.dart` painters, `features/progression/sig_collection.dart` |
| Journey Rewards | `game/economy/journey_rewards.dart`, `game/progression/journey_state.dart`, `player_journey.dart` | `features/journey/` |
| Power Spin | `game/economy/power_spin.dart`, `game/progression/spin_state.dart`, `player_spin.dart` (injected RNG and day) | `features/spin/` |
| Album NEW markers | `game/progression/player_album.dart`, `rewards_state.dart` | collection screen, hub badge |
| Victory prestige | `game/levels/level_prestige.dart` | `shared/signature/sig_circuit_complete.dart` |
| Power Deals | `game/purchases/power_deals.dart`, `PurchaseProduct.isPowerDeal` | `features/purchases/sig_power_deal_card.dart` |
| Device voices | — | `SigSound.voiceOf`, lazily loaded |
| Looks (cosmetics, D-073) | `game/cosmetics/` (catalog, `CosmeticsState`), `game/progression/player_cosmetics.dart` (buy once under `cosmetic:<id>`, equip, unequip) | `features/cosmetics/`; colours only in `app/theme/cosmetic_looks.dart`, applied through `SignaturePalette.restyled` |
| Achievements (D-073) | `game/progression/achievements.dart` (derived from the save) | `features/profile/sig_achievements.dart`, `sig_profile_hero.dart`, `sig_profile_parts.dart` |
| Board feel (17.3) | — | `game/board/sig_feel.dart`, `sig_board_layers.dart`; `shared/signature/sig_play_backdrop.dart` |
| Reward motion (17.4) | — | `shared/signature/sig_reward_flight.dart`, `features/events/sig_crate_opening.dart`, `shared/signature/sig_shine.dart` |
| P9 budget corrections (D-073) | `tool/campaign/budget_corrections.dart` (tool only; segments carry content version 3) | — |

Save v9 adds `rewards` (`journey`, `spin`, `seenDevices`) with a migration
from v8 (`game/save/save_migrations.dart`). Save v10 adds `cosmetics`
(`owned`, `equipped`) with a migration from v9 that leaves the wallet
untouched; `encodeSession` moved to `game/save/save_session_codec.dart`. `PlayerRejection` lives in its
own file and is re-exported by `player_state.dart`.

## 7.2 Phase 18 illustrated art and music (D-074, D-075)

| Concern | Where | Notes |
|---|---|---|
| Asset paths | `app/art/art_assets.dart` (`ArtAssets`) | WebP under `assets/art/`; `mascotImage` decodes at a fixed width so precache and widget share one cache entry |
| Canvas rasters | `app/art/art_rasters.dart` (`RasterSet<K>`) | device, booster, crate, world, trophy and icon sets, decoded lazily at a fixed size by `loadArtRasters()` from the launch screen (never awaited). Painters fall back to the code-drawn art while a set is not loaded, so unit tests need no images |
| Power-state grading | `app/theme/art_tones.dart` | colour filters for unpowered/fault; the powered look, halo, pop and fault flash stay in code |
| Living Home | `features/menu/island/` | island scene, buildings tied to progression, day/night; reduced motion paints one still frame |
| Mascot Ohmi | `shared/signature/sig_mascot.dart` | blank-visor raster; eyes, blinks, glances and poses in code (`SigMotion.mascot*`) |
| Music | `services/audio/music_player.dart` (`MusicPlayer`, `LoopMusic`) | optional, own preference (`settings.music`), follows app lifecycle, never blocks; `null` provider in tests |

Rules, rewards and economy are untouched by Phase 18: the art only reads
existing state.

## 8. Testing strategy

| Layer | Tooling | Location |
|---|---|---|
| Pure Dart circuit/levels | `flutter_test` (`test`) | `test/game/circuit/`, `test/game/levels/` |
| Controllers | `ProviderContainer` + fakes | `test/features/` |
| Flame components | `flame_test` (`testWithGame`) | `test/game/` |
| Widgets/screens | `testWidgets` + `pumpFrames` helper | `test/app/`, `test/features/` |
| On-device flows | `integration_test` | `integration_test/` |
