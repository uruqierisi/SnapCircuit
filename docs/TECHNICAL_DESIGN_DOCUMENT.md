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

## 3. Levels, solver, generation (Phase 3, implemented)

Modules (all pure Dart, D-033 guard): `lib/game/solver/`, `lib/game/levels/`,
`lib/game/generation/`, `lib/game/boosters/` (booster ids only until Phase 7).
Tools: `tool/generate_campaign.dart`, `tool/validate_campaign.dart`,
`tool/campaign/` (spec, builder, report).

**Level JSON** (`assets/levels/campaign_v1.json`, schema 1, D-038). Top level
`{schemaVersion, campaignId, version, levels}`. Each level has every key below
(nullable keys may be `null`). Unknown keys are rejected:

```json
{ "id": "c008", "number": 8, "origin": "handcrafted", "seed": null,
  "generatorVersion": null, "difficulty": "easy", "tutorial": "branch_tee",
  "rows": 3, "cols": 3, "tiles": ["C2 C0 S0", "S0 T0 C3", "S1 C2 S1"],
  "sources": [{"id": "s1", "row": 1, "col": 0, "side": "W", "channel": 0}],
  "receivers": [{"id": "r1", "kind": "lamp", "row": 0, "col": 2, "side": "E",
                 "channel": 0, "required": true}, {"id": "r2", "…": "…"}],
  "objectives": [], "disabledBoosters": [],
  "moveBudget": 12, "stars": {"three": 8, "two": 10},
  "solution": {"tiles": ["C2 C1 S1", "S1 T2 C3", "S1 C0 S1"], "cost": 7, "costIsProvenMinimum": true},
  "metrics": {"solutionCost": 7, "rotatableTiles": 9, "…": 0},
  "validation": {"solverVersion": 1, "solverStatus": "optimal", "solverNodes": 27} }
```

Tile token: type letter (`S` straight, `C` corner, `T` tee, `X` cross, `E`
empty), orientation digit `0–3`, then optional `L` for locked. Rows are
space-separated. Decoding (`LevelCodec`) is strict and reports a JSON path
(`LevelFormatException`, e.g. `campaign.levels[3].sources[0].side`). Structural
puzzle rules come from `CircuitPuzzle.validate` (terminal on boundary, unique
anchors and ids, channel has a source).

**Validation** (`LevelValidator`, no search, runs on every `Campaign.parse`):
- The witness has the start's size, types and locks.
- The witness solves, as checked by `CircuitAnalyzer`.
- The stored cost equals the recomputed `rotationCost`.
- The start is not solved.
- `moveBudget ≥ cost`, `cost ≤ 3★ ≤ 2★ ≤ budget`.
- The metrics recompute.
- Generator metadata matches the origin.
- Campaign-wide: ids are unique and numbers run 1..n in order.

**Rotation cost** of a tile = clockwise taps from its current ports to the
target ports (`Tile.turnsToReach`, player-aware: locked, cross and empty tiles never
change).

**Solver** (`CircuitSolver`, version 1; `SearchModel` holds the precomputed
domains, and `BranchAndBound` holds the search). It is general: it solves any board
state, including ones produced by play, and never replays a scramble.
- Variables are rotatable tiles. Each domain is the distinct port masks reachable by
  tapping, with their tap costs. Cells next to a required receiver keep only options
  that face it. If any such cell has no option, the puzzle is unsolvable at the root.
- Order: BFS from required receivers, then from sources.
- Depth-first branch-and-bound on total taps. At each node it builds the
  components of the assigned cells and prunes when:
  - a component holds two channels, which is monotone and cannot be undone; or
  - a sealed component with a required receiver lacks its channel.
- Otherwise a lower bound adds, per unsatisfied receiver, the cheapest tap path to a
  source of its channel. This is a Dijkstra over (cell, entry side) using each
  cell's cheapest option that links the two sides. The bound is admissible, so
  pruning `base + bound ≥ best` is sound.
- Unassigned cells finish with their cheapest option. Every solution is re-verified
  with `CircuitAnalyzer`; a mismatch throws.
- Results (`SolveStatus`):
  - `optimal`: search exhausted, or best = root bound. This is the only status
    that claims a proven minimum.
  - `feasible`: a verified solution whose cost is only an upper bound
    (node budget or `optimize: false`).
  - `unsolvable`: search exhausted with no solution, so the proof is complete.
  - `unknown`: budget exhausted without a solution. A timeout is never reported as
    unsolvable.
- Deterministic: there is no randomness or hashing in the search order, so the same
  node count comes back every run. `solveInBackground` runs it in `Isolate.run`.
  Hint, Hammer and Shuffle (Phase 7) use it off the UI isolate and fall back to the
  stored witness on `unknown`.
- Cross-checked against exhaustive enumeration on 400 random boards up to 3×3 in
  the tests (optimal cost and unsolvable proofs). The independent review repeated
  the check on about 2,700 boards up to 4×5 with 0 mismatches (D-039).
- Every player-reachable state of a solvable level is solvable, because rotations
  are cyclic. The stored witness is always a valid target, which makes it the
  fallback when the node limit is hit.

**Generator** (`LevelGenerator`, version 1). Uses `SeededRandom` (mulberry32,
pinned by reference vectors, independent of `dart:math`; D-039).
1. Place terminals on distinct boundary cells.
2. Route each receiver to its channel's tree using a randomly weighted shortest path
   (tees and crosses appear where branches join).
3. Fill the remaining cells with decoys and empty cells, and lock tiles (alternating
   circuit and decoy tiles).
4. Check that the solved layout really solves, then scramble so the start is not
   solved.
5. Re-solve from the start. The solver's optimum replaces the generator witness.
6. Accept the level only when its cost is in the band's range.

Duplicates are rejected with `puzzleSignature`. It covers the powered circuit's
port masks, the empty cells and the terminals, canonicalised over the 8 symmetries
of a square or the 4 of a rectangle. Decoys are ignored.

**Campaign build** (`dart run tool/generate_campaign.dart`):
- Levels 1–10 are handcrafted (`tool/campaign/campaign_spec.dart`: a solved board
  plus per-tile scramble taps). Levels 11–100 come from band parameters.
- Milestones 20, 30 … 100 are curated as the highest difficulty score of 6
  candidates.
- Budget and stars come from `MoveBudgetPolicy` (D-040).
- `--check` rebuilds and byte-compares the committed file (reproducibility).

**Independent validation** (`dart run tool/validate_campaign.dart --report
docs/CAMPAIGN_VALIDATION_REPORT.md`):
- Strict load.
- A fresh solve of every start, which must match proven costs.
- 3 random player-modified states per level, re-solved and verified.
- A duplicate-layout check.
- Measured timings.

It exits non-zero on failure. `test/game/levels/campaign_asset_test.dart` repeats
the same checks in `flutter test`, adds the GDD band table and mechanic
introductions, and regenerates sampled levels.

## 4. Game session and state machine (Phase 4, implemented)

Pure `GameSession` (attempt-scoped, immutable, `lib/game/state/`) inside the
`PlayerState` aggregate (`lib/game/progression/`). `PlayerController`
(Riverpod `AsyncNotifier`, `lib/features/gameplay/`) persists every committed
command before publishing it. Implemented phases (D-042): `Playing`, `Paused`,
`OutOfMoves`, `Won(stars)`, `Failed`, `Abandoned`. Loading, Ready and Exiting are
screen states (Phases 5–6). BoosterSelection, ResolvingAction and Recovering arrive
with async boosters and ads (Phases 7 and 10). The target diagram below is
unchanged:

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

## 5. Input and animation policy (Phase 5, implemented)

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
- Implemented in `lib/game/board/` (`CircuitBoardGame`, `TileComponent`,
  `TerminalComponent`, `BoardLayout`, `PowerView`) and `lib/features/gameplay/`.
  Taps go `TileComponent` → `CircuitBoardGame.tapCell` → `PlayerController.play`
  (synchronous, write-behind save, D-045) → `present(session)`. A new attempt id
  rebuilds the board with an opening power sweep; the same attempt animates only
  what changed. Power fades start once rotations settle, staggered by flow depth.
- **Phase 5.5 (D-055) replaced that renderer.** `SigBoardGame` draws a
  `BoardScene`. Production uses `PuzzleScene`, which wraps the live
  `GameSession` and its cached `CircuitAnalysis`. Taps go from
  `SigGameplayScreen.tapAt` to `PlayerController.play`, which still saves
  write-behind. A win is settled immediately and the animation follows; the
  pulses read flow depth only along engine-connected paths.
- Stored solutions are revalidated by `WitnessPlanner` before any use (D-047).

## 6. Progression, economy, boosters (Phases 4, 7, 8)

- `EconomyConfig` (versioned, defaults from GDD §11–12, §14) is injected everywhere.
  Widgets never contain numbers.
- `Wallet` uses a transaction ledger keyed by `TransactionId`. Applied ids persist
  (a bounded, pruned set). Balance is never negative.
- `LivesState` stores the count + `regenAnchor` (UTC epoch ms). `refresh(now)` adds
  ⌊elapsed / `lifeRegen`⌋ (3 min since D-060), caps at 5, and clears the anchor when full. A backward clock jump
  (`now < anchor`) re-anchors to `now` and never grants lives. A non-finite or far-future
  anchor is reset.
- Boosters are pure functions `(session, config) → BoosterResult`. Charging happens in
  the same transaction as the board change.
- Daily features use the **local calendar date** (`yyyy-mm-dd`) from an injected clock.
  Implemented in Phase 9 (D-061):
  - The app converts the clock to a local day number (`LocalDay`). Rules only
    compare day numbers.
  - `DailyState` holds the claims count, the last claim day, recent active
    days, the last Full Voltage bonus day, the last paid challenge day and the
    challenge win count.
  - `PlayerDaily` claims rewards, wins challenges and pays the Voltage bonus.
    Each payment has a per-day transaction id, so a retry never pays twice.
  - `DailyChallenge` (`lib/game/daily/`, pure) seeds the generator from the
    date and the versioned generator. It verifies the puzzle with the solver,
    tries up to 8 seeds, then falls back to a validated campaign level (21–80)
    chosen by date.
  - The challenge's level id is `daily-yyyy-mm-dd`, with number 0.
    `Campaign.withExtra` makes it playable by id. The save codec rebuilds it
    from the date, so an attempt saved before midnight still resumes.
  - Challenges are built off the UI thread with `compute`.

### 6a. Power events (Phase 10, D-063)

The pure module `lib/game/events/` holds the calendar and the balancing:

- `EventConfig` builds the calendar and carries every tuning value.
  - `scheduledOn(day)` is plain arithmetic on local day numbers. It uses floor
    division for 3-day blocks, so days before the anchor work too.
  - `byId` parses `key-startDay`.
- `EventTemplate`, `EventMilestone` and `ScheduledEvent` describe the events.
- `EnergyCrate` holds fixed contents.
- `EventsState` and `EventProgress` are saved under `events` in save v5.

The rules live in the extension `PlayerEvents`
(`lib/game/progression/player_events.dart`):

- `eventViews(...)`: the running events and the ended ones still in their
  grace period.
- `recordEventWin(...)`: adds a win's progress, capped at the final
  milestone.
- `openCrate(...)`: pays a crate. Each item uses the transaction id
  `event:<id>:<milestone>:<item>`, and the claim is stored in the same state
  as the payment.
- `settleExpiredEvents(...)`: auto-delivers reached crates once an event is
  past its grace period, then drops its progress.
- `settleWithEvents(...)`: the controller's settle. The win, its reward and its
  event progress are saved as one document.

Rewards (coins and boosters, including the overflow rule) go through the
shared `PlayerRewards.grant` used by daily rewards. The app layer is in
`lib/features/events/`:

- `SigEventsEntry` is the Home button. It also delivers expired crates once
  per visit.
- `SigEventsSheet` shows the events.
- `SigEventCard` is a single generic card used for every event type.
- `SigCrateSheet` shows a crate. Only its first OPEN tap counts.
- `SigEventIcons` paints the reactor, the crates and the metric icons.

### 6b. Advertising (Phase 11, D-064)

**Pure rules.**

- `lib/game/ads/`:
  - `AdConfig` holds every rule and number;
  - `AdState` is saved under `ads` in save v6: today's count, reward
    tokens kept for 2 days, and interstitial pacing;
  - `InterstitialPolicy.decide` returns a verdict.
- The `PlayerAds` extension: `claimWatchReward`, `adExtraMoves`,
  `adExtraLife` (each pays a completion token once), `countAdCompletion`
  (called by the controller's settle for campaign wins) and
  `recordInterstitial`.

**Services (`lib/services/ads/`).**

- `AdService`, with the `AdResult` sealed type.
- `NoAdService`: the release default.
- `DevAdService`: debug only.

**App (`lib/features/ads/`).**

- `adServiceFor` is the release guard.
- `watchRewardedAd` shows an ad and applies its reward only on completion.
- `interstitialAtBreak` checks the policy at the NEXT break.
- Surfaces: `SigWatchEarnEntry` / `Sheet` and `SigDevAdSheet`, plus the
  `SigGameplayAds` mixin for recovery.

### 6c. Milestone celebrations (Phase 11.5, D-065)

**Pure rules.**

- `lib/game/milestones/`: the sealed `Milestone` type, with subtypes
  `DeviceMilestone`, `SectorMilestone`, `EventMilestoneReached` and
  `CampaignMilestone`, each with a stable `key`.
- `Milestones.achieved(progress, campaign, events, eventConfig)` lists the
  reached milestones.
- `PlayerCelebrations.pendingCelebrations` returns the reached milestones
  minus `celebrated`. `markCelebrated` records keys and prunes the keys of
  events that are gone.
- Save v7 adds `celebrated`, a sorted list. A null value, after migration,
  is back-filled by the codec.

**App.**

- `celebratePending(context, ref)` marks the pending milestones through
  `controller.command`, then shows `SigCelebrationOverlay` in a general
  dialog.
- The overlay drives `CelebrationTimeline`, a set of pure beats, with
  `SigCelebrationCard`, `CelebrationRevealPainter` and
  `SectorNetworkPainter`.
- `SigGameplayCelebrations` overrides the flow hooks `onVictoryShown` and
  `beforeBreak`.
- `SigCelebrationGate` wraps the hub.

## 7. Persistence (Phase 4, implemented, D-041)

- One versioned JSON **save document** behind a `SaveRepository` interface:
  progress, wallet, lives, inventory, collection, dailies, active attempt, and
  applied transaction ids.
- Preferred implementation: a file in the app support directory, written to a
  temp file, flushed, then **atomically renamed**. The previous good save is kept as
  `.bak`. On a parse or validation failure, load `.bak`. If both fail, keep the corrupt
  file aside for diagnosis and start fresh **only** after recording the incident.
  This uses `path_provider` (official), recorded in D-041. Implemented as
  `FileSaveStore` + `SaveRepository`. An attempt that no longer matches its level
  (for example after a campaign update) is dropped on load and reported
  (`discardedAttempt`); the rest of the save is kept.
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
rendering is decided in D-029 at Phase 6. Resting tiles are rasterised once at
device resolution and blitted (`TileRaster`, D-046); moving parts are painted live.

## 10. Performance budgets

| Item | Budget |
|---|---|
| Frame | 16.7 ms (60 fps). No sustained jank in ordinary play |
| Connectivity analysis (7×7) | < 0.5 ms on the UI isolate |
| Runtime solver (hint/shuffle) | background isolate, ≤ 300 ms target with fallback |
| Cold start to first Flutter frame | measured on a release build (U-5) |
