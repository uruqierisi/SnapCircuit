# SNAP CIRCUIT

**ROTATE. CONNECT. IGNITE.**

A premium electrical circuit puzzle game for iOS and Android, built with
Flutter and the Flame engine. Rotate circuit tiles to route power from sources
to every receiver device.

**Developer:** ElevateUrBox · https://elevateurbox.com

**Created by elevateurbox.com**

> **Status: in development.** The 100-level game runs in the approved
> "SNAP CIRCUIT Signature" design (Phase 5.5, branch
> `feature/phase-5.5-production-design`). Boosters are visible but not yet
> active. Physical-device and iOS testing are pending. See
> [`docs/PROJECT_STATUS.md`](docs/PROJECT_STATUS.md).

## Quick start

```bash
flutter pub get --enforce-lockfile
flutter emulators --launch <your-avd-id>
flutter run                              # the game
flutter run -t lib/design_lab/main.dart  # internal design lab (dev tool)
```

Full instructions: [`docs/SETUP.md`](docs/SETUP.md)

## Quality gates

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter build apk --debug
```

## Documentation

| Doc | Purpose |
|---|---|
| [`AGENTS.md`](AGENTS.md) / [`CLAUDE.md`](CLAUDE.md) | Rules for AI coding agents (Codex, Claude Code) |
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | Module boundaries, logic/render split, state and persistence |
| [`docs/DECISIONS.md`](docs/DECISIONS.md) | Technical decision log |
| [`docs/SETUP.md`](docs/SETUP.md) | Toolchain, emulator, run, test, build, future iOS |
| [`docs/GAME_DESIGN_DOCUMENT.md`](docs/GAME_DESIGN_DOCUMENT.md) | Gameplay, economy and feature rules (source of truth) |
| [`docs/TECHNICAL_DESIGN_DOCUMENT.md`](docs/TECHNICAL_DESIGN_DOCUMENT.md) | Engine, solver, state machine, persistence design |
| [`docs/DEVELOPMENT_ROADMAP.md`](docs/DEVELOPMENT_ROADMAP.md) | Phases, status, acceptance criteria |
| [`docs/TEST_STRATEGY.md`](docs/TEST_STRATEGY.md) | Test layers, coverage targets, property tests |
| [`docs/BRAND_GUIDELINES.md`](docs/BRAND_GUIDELINES.md) | Official identity, logo usage, attribution, app icon |
| [`docs/DESIGN_SYSTEM.md`](docs/DESIGN_SYSTEM.md) | Design tokens, typography, colour, tiles, motion, accessibility |
| [`docs/ASSET_INVENTORY.md`](docs/ASSET_INVENTORY.md) | Validated assets, derivatives, fonts, missing art/audio, licensing |
| [`docs/PRE_DEVELOPMENT_REPORT.md`](docs/PRE_DEVELOPMENT_REPORT.md) | Pre-development decisions, validation, readiness |
| [`docs/DESIGN_REFERENCES.md`](docs/DESIGN_REFERENCES.md) | Inventory of V5 visual references (Unity-captured, visual-only) |
| [`docs/PROJECT_STATUS.md`](docs/PROJECT_STATUS.md) | Current phase, open issues, pending decisions |
| [`docs/PHASE_0_REPORT.md`](docs/PHASE_0_REPORT.md) | Phase 0 verification report |
| [`docs/PHASE5_5_PRODUCTION_INTEGRATION_REPORT.md`](docs/PHASE5_5_PRODUCTION_INTEGRATION_REPORT.md) | Phase 5.5: production design, evidence, timings, backlog |

---

SNAP CIRCUIT © ElevateUrBox. Fonts: Space Grotesk and Barlow Condensed, SIL Open Font License 1.1.
