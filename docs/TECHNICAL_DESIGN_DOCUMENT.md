# SNAP CIRCUIT — Technical Design Document

_Version 1.0 · 2026-12-12. Implements `GAME_DESIGN_DOCUMENT.md`. Module
boundaries: `ARCHITECTURE.md`. Decisions: `DECISIONS.md` (D-032 onward).
Sections describe the target design. Status per phase: `DEVELOPMENT_ROADMAP.md`._

## 1. Principles

1. **Rules in pure Dart, pixels in Flame, chrome in Flutter.** Everything under
   `lib/game/{circuit,levels,generation,state,boosters,economy,progression}` is
   pure Dart (no `package:flutter`, no `package:flame`, no `dart:ui`). A test
   enforces this. Pure code can run in isolates and in `dart run` tools.
2. **One authoritative gameplay state.** The pure `GameSession` owns logical state.
   Flutter and Flame only render it and send commands.
3. **Deterministic.** No wall-clock reads or unseeded randomness inside rules.
   Clocks and RNG are injected.
4. **Immutable values.** Each command returns a new state, which makes undo,
   persistence and tests straightforward.
5. **Config, not constants.** Economy, progression and ad pacing come from versioned config objects.

The module layout keeps the approved `lib/game/<module>/` structure (D-033)
instead of the GDD §36 `domain/` example, which the GDD explicitly allows.

## 2. Circuit engine (`lib/game/circuit/`, Phase 2)

| Type | Role |
|---|---|
| `Direction` (enum N, E, S, W with bit 1/2/4/8) | `opposite`, `rowDelta/colDelta`, `rotatedClockwise` |
| `PortMask` (extension type over `int`, 0–15) | port set: `has`, `rotatedClockwise(turns)`, `count`, iteration |
| `TileType` (enum straight, corner, tee, cross, empty) | base mask, distinct orientation count |
| `Tile` | `type`, canonical `orientation` (`quarter turns % period`), `locked`. Derived `ports`. `isRotatable` / `rotatesMeaningfully`. Player-aware `turnsToReach` / `reachablePorts` |
| `GridPosition` | `(row, col)` value |
| `Board` | immutable rows × cols grid, row-major. Tile id = row-major index (topology is fixed, so the id is stable). `rotate(pos)` → `RotationOutcome` (sealed: `Rotated`, `RotationBlockedLocked`, `RotationWithoutEffect`) |
| `ChannelId` (extension type over `int`) | circuit channel. Colour and shape mapping lives in the theme |
| `TerminalAnchor` | boundary cell + outward `side` |
| `PowerSource` / `Receiver` (+ `DeviceKind`) | terminals. A receiver has a channel and a `required` flag |
| `CircuitPuzzle` | board + terminals. `validate()` returns typed `PuzzleIssue`s. `CircuitPuzzle(...)` throws `InvalidPuzzleException` |
| `CircuitAnalyzer.analyze(puzzle)` → `CircuitAnalysis` | components, channel sets, powered/shorted cells, flow depth, receiver states, `isSolved` |

**Connectivity algorithm.**
1. Label connected components by iterative BFS over cells in row-major order
   (deterministic ids). An edge exists only when both tiles expose reciprocal ports.
2. Attach each source whose cell exposes the source side. Add its channel to the
   component's channel set.
3. Multi-source BFS from the source cells gives the **flow depth** (hops from the
   nearest feeding source). This is the ordering for the electricity animation.
4. Receiver state: if the cell doesn't face the receiver, the state is `unpowered`.
   Otherwise, from the component's channel set: `{}` → unpowered,
   `{own}` → powered, `{own, others…}` → conflicted, `{others}` → wrongChannel.
5. `isSolved` = every required receiver is powered (later: plus level objectives).

Cost is O(cells + terminals). Measured 2026-12-12: **≈ 11.5 µs per 7×7
analysis** (3 sources, 6 receivers, AOT build on the Windows dev desktop). Mobile
numbers are measured during Phase 5 profiling.

**Powered state is derived, never stored** in tiles. Rendering reads `CircuitAnalysis`.

## 3. Levels, solver, generation (Phase 3)

**Level JSON** (`assets/levels/campaign_v1.json`, one document, `schemaVersion`):

```json
{ "schemaVersion": 1, "generatorVersion": 1, "levels": [ {
  "id": "c001", "number": 1, "seed": null, "rows": 3, "cols": 3,
  "tiles": ["S1", "C0L", "E", ...],
  "sources": [{"id": "s1", "row": 0, "col": 1, "side": "N", "channel": 0}],
  "receivers": [{"id": "r1", "kind": "lamp", "row": 2, "col": 1, "side": "S", "channel": 0, "required": true}],
  "moveBudget": 8, "stars": {"three": 2, "two": 5},
  "difficulty": "tutorial", "tutorial": {"step": "rotate_straight"},
  "boosters": ["undo"], "objectives": [],
  "solution": {"orientations": [1, 0, 0, ...], "cost": 2, "costIsProvenMinimum": true},
  "validation": {"solver": "1", "nodes": 412}
} ] }
```

Tile token: type letter (`S` straight, `C` corner, `T` tee, `X` cross, `E` empty) +
orientation digit + optional `L` for locked. Parsing is strict: an unknown field
or an invalid value rejects the level with a precise error.

**Rotation cost** of tile t from orientation a to b = `(b − a) mod period(t)`,
where period is 2 for straight and 4 for corner and tee (clockwise-only taps).

**Solver** (pure Dart, `lib/game/levels/solver/`):
- Variables are unlocked tiles with period > 1. Domains are distinct orientations, ordered by
  cost from the current board.
- Constraints: every required receiver powered and pure. Prunes on (a) a
  receiver whose facing cell can never face it, (b) partially assigned regions
  where a sealed component holds a required receiver but no compatible source,
  (c) a channel short among already-fixed tiles.
- Variable order: BFS outward from terminals. Tiles that no terminal path can
  reach are left as they are (cost 0). They can't affect the win condition, because dangling
  ports are legal.
- Branch-and-bound on rotation cost with a node budget. It reports
  `costIsProvenMinimum` only when the search completed within the budget, otherwise
  `upperBound`. If the budget runs out before any solution is found, the result is
  `unknown`. At runtime the level's stored witness is the fallback.
- Runtime use (Hint, Hammer, Shuffle) runs in `Isolate.run` with a time budget, never
  on the UI isolate.

**Generator** (`lib/game/generation/`, run by `dart run tool/generate_campaign.dart`):
seeded `Random(seed)` with a versioned algorithm (GDD §9). It writes candidates, the
solver validates them, accepted levels are exported, and
`CAMPAIGN_VALIDATION_REPORT.md` is generated. A test (`campaign_validation_test`)
re-verifies every shipped level: schema, solvability with the witness, a start that
isn't solved, budget ≥ cost, thresholds ordered, and deterministic loading.

## 4. Game session and state machine (Phase 4)

Pure `GameSession` (attempt-scoped, immutable) + `GameSessionController`
(Riverpod `Notifier`) that persists after every committed command.

```
Loading → Ready → Playing ⇄ BoosterSelection
                  Playing → ResolvingAction → Playing | Won | OutOfMoves
                  Playing ⇄ Paused
                  OutOfMoves → Recovering → Playing | OutOfMoves
                  OutOfMoves → Failed (finalised: life −1, exactly once)
                  Won / Failed → Exiting
```

- States are sealed classes. Transitions are total functions. Illegal commands
  return a typed rejection, never an exception or a silent mutation.
- Every attempt has an `AttemptId`. Async results (ads, solver isolates) carry
  the attempt id and a command id, and stale results are dropped.
- Move history holds manual rotations (tile, previous orientation, moveCost).
  Hammer and Shuffle push a **barrier**.
- Win is evaluated before out-of-moves on every command.

## 5. Input and animation policy (Phase 5)

- Flame `TapCallbacks.onTapUp` per tile → one `RotateTile(pos)` command. The
  session applies it synchronously, so the logical state is current immediately.
- Each tile component keeps a **visual target angle**. Every accepted rotation adds
  +90° to the target, and the component eases toward it (`Motion.tileRotate`,
  easeOutBack). Rapid taps queue naturally without freezing the board. Taps
  rejected by the session (locked, out of moves, finished) play refusal feedback only.
- Electricity animation reads `flowDepth` and the per-component channel colour, staggered
  by `Motion.powerFlowPerTile`. Reduced motion means instant state with a fade.
- The board is laid out from `LayoutTokens` (≈ 90 % width, square tiles,
  `Radii.forTile`) and centred and constrained on wide or landscape screens (U-3).

## 6. Progression, economy, boosters (Phases 4, 7, 8)

- `EconomyConfig` (versioned, defaults from GDD §11–12, §14) is injected everywhere.
  Widgets never contain numbers.
- `Wallet` uses a transaction ledger keyed by `TransactionId`. Applied ids persist
  (a bounded, pruned set). Balance is never negative.
- `LivesState` stores the count + `regenAnchor` (UTC epoch ms). `refresh(now)` adds
  ⌊elapsed / 30 min⌋, caps at 5, and clears the anchor when full. A backward clock jump
  (`now < anchor`) re-anchors to `now` and never grants lives. A non-finite or far-future
  anchor is reset.
- Boosters are pure functions `(session, config) → BoosterResult`. Charging happens in
  the same transaction as the board change.
- Daily features use the **local calendar date** (`yyyy-mm-dd`) from an injected clock.

## 7. Persistence (Phase 4, resolves D-005)

- One versioned JSON **save document** behind a `SaveRepository` interface:
  progress, wallet, lives, inventory, collection, dailies, active attempt, and
  applied transaction ids.
- Preferred implementation: a file in the app support directory, written to a
  temp file, flushed, then **atomically renamed**. The previous good save is kept as
  `.bak`. On a parse or validation failure, load `.bak`. If both fail, keep the corrupt
  file aside for diagnosis and start fresh **only** after recording the incident.
  This needs `path_provider` (official). The final choice is recorded in DECISIONS at Phase 4.
- `migrations[v] : Map → Map` chain, tested with fixtures of every older version.
- Settings stay in SharedPreferences (D-005).

## 8. Services (Phases 6–10)

`AudioService` (flame_audio, preloaded, pooled SFX, lifecycle pause),
`HapticsService`, `AdService` (no-op / fake / test / provider),
`AnalyticsService` (no-op default), `UrlLauncher` (About link). All are
interfaces, wired in `main.dart`, and faked in tests.

## 9. Rendering and assets

Tiles, conduits, terminals and most devices are **drawn procedurally** on Canvas
from design tokens (crisp at every size, themeable, no bitmap licensing). Logo
rendering is decided in D-029 at Phase 6.

## 10. Performance budgets

| Item | Budget |
|---|---|
| Frame | 16.7 ms (60 fps). No sustained jank in ordinary play |
| Connectivity analysis (7×7) | < 0.5 ms on the UI isolate |
| Runtime solver (hint/shuffle) | background isolate, ≤ 300 ms target with fallback |
| Cold start to first Flutter frame | measured on a release build (U-5) |
