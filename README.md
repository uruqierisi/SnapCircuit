# SNAP CIRCUIT

**ROTATE. CONNECT. IGNITE.**

An original portrait mobile puzzle game for iOS and Android, built with Flutter
and the Flame engine. Rotate circuit tiles to route power to every destination.

> **Status: Phase 0 complete and approved.** This covers the environment, architecture and a
> smoke-test app only. Gameplay has not been implemented yet. See
> [`docs/PROJECT_STATUS.md`](docs/PROJECT_STATUS.md).

## Quick start

```bash
flutter pub get --enforce-lockfile
flutter emulators --launch <your-avd-id>
flutter run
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
| [`docs/DESIGN_REFERENCES.md`](docs/DESIGN_REFERENCES.md) | Inventory of V5 visual references (Unity-captured, visual-only) |
| [`docs/PROJECT_STATUS.md`](docs/PROJECT_STATUS.md) | Current phase, open issues, pending decisions |
| [`docs/PHASE_0_REPORT.md`](docs/PHASE_0_REPORT.md) | Phase 0 verification report |
