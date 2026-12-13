# Phase 6 — Boosters and Performance

_2026-12-13 · branch `feature/post-5.5-commercial-development` · decisions D-056,
D-057_

## 1. Summary

| Item | Status |
|---|---|
| Five boosters functional, GDD §12 rules | **Fully implemented, verified** (unit, widget, all 100 levels) |
| Out of Moves recovery in the same attempt | **Fully implemented, verified** (widget test) |
| Save v2 (inventory and session counters) with v1 migration | **Fully implemented, verified** (fixtures) |
| Rapid-tap audio optimisation | **Implemented and unit-verified** (platform calls per sound 5 + focus → 2). Effect on frame times **not resolvable on the emulator**, and **hardware verification is pending** (OPPO A72 not connected this session) |
| `lib/services` coverage | **73 % → 95.1 %** (audio wrapper tested against mocked platform channels) |
| Isolated test install on devices (`-P snapTestId=true`) | **Implemented, verified** on the emulator |

## 2. Boosters

| Booster | Unlock level | Price (coins) | Free per attempt | Effect |
|---|---|---|---|---|
| Undo | 3 | 15 | 3 | Reverts the last rotation and refunds its move. It never crosses a Hammer or Shuffle barrier |
| Hint | 5 | 40 | — | Highlights one wrong tile and how many turns it needs. Moves nothing |
| Free Turn | 8 | 25 | — | The next rotation costs no move. Arming and cancelling are free |
| Hammer | 12 | 80 | — | Snaps a chosen wrong tile into its solved orientation. A tile that is already right is refused free |
| Shuffle | 15 | 50 | 1 | Re-orients the board into a new, proven-solvable state. Moves are kept |

**Payment.**
- **Order.** Free allowance first, then owned inventory (save v2, up to 99 per
  type), then coins.
- **Atomic step.** Payment and effect are one `PlayerState` step, with a
  wallet-deduplicated transaction id.
- **Double taps.** `PlayerController.act()` is synchronous, so a double tap is
  one charge. The widget test taps Hint twice while it is solving.

**Correctness.**
- **Targets.** Hint and Hammer target a solution of the *current* board.
  - First source: a bounded background solve (40 000 nodes, isolate).
  - Fallback: the stored witness, revalidated by `WitnessPlanner`.
  - An exhausted budget is never reported as "unsolvable".
- **Shuffle.** It is proven solvable within the moves left and keeps locks and
  tile types. It is deterministic per attempt and shuffle count. It was
  verified on all 100 levels (`test/game/boosters/booster_planner_test.dart`).
- **Out of Moves recovery.** The failure panel offers UNDO, FREE TURN and
  `+5 MOVES · 75`, each continuing the same attempt without spending a life.
  RETRY still costs one life.

**UI.**
- **Tray badges.** Free count (`FREE n`), price (red when unaffordable), or the
  unlock level.
- **Tag line.** It shows the armed instruction, the note, or `NEW · …` on a
  booster's unlock level.
- **Locked boosters.** They explain themselves and charge nothing.
- **Semantics.** Each tool carries the same information.

## 3. Audio: root cause and fix

**Before.** Every sound play:
- re-sent the player mode, volume and source;
- stopped and resumed;
- requested Android audio focus.

That is about five platform-channel calls plus a focus request per sound. A
tap plays three to four sounds (tap, rotate, snap, connection cue).

**After (D-057).**

| Change | Effect |
|---|---|
| `SigVoice` per sound, loaded once (mode, context, release mode, volume, source) | No per-play configuration |
| A play is `stop` + `resume` | 2 platform calls per sound |
| `AudioContextConfigFocus.mixWithOthers` (Android focus `none`) | No focus request per tap; the player's own music is no longer interrupted |
| Coalescing: a sound whose start is still in flight is skipped | Rapid taps never queue platform work |
| `warmUp()` behind the splash | The first tap of a session pays no load |
| Failed loads retried on the next play | A slow emulator load no longer silences a sound for the session |

**Verification.**
- `test/services/audio/audioplayers_voice_test.dart` checks the exact channel
  calls against a mocked `xyz.luan/audioplayers`:
  - loading sends `create`, `setAudioContext` (focus none), `setPlayerMode`
    (lowLatency), `setReleaseMode`, `setVolume` and `setSourceUrl` once;
  - a play sends exactly `stop`, `resume`.
- `sig_feedback_live_test.dart` covers warm-up, shared loads, coalescing,
  retry, stop, dispose and error containment.

### Measurements (profile build, emulator-5554, test app id)

Raw logs and JSON: `build/evidence/phase6/perf_*`. Table:
`build/evidence/phase6/perf_comparison.md`.

| Scenario | Before | After, run 1 | After, run 2 |
|---|---|---|---|
| `rapid_taps_7x7_l100` raster p95 | 47.6 ms | 42.9 ms | 49.0 ms |
| `rapid_taps_7x7_l100` total p95 | 116.9 ms | 91.3 ms | 113.9 ms |
| `rapid_taps_…_no_audio` raster p95 (control) | 19.8 ms | 28.1 ms | 26.8 ms |
| `board_7x7_l100_idle` raster p95 (no sound) | 20.2 ms | 24.1 ms | 38.8 ms |

**Honest reading.**
- **Inconclusive.** The emulator's noise is larger than the effect. Idle scenes
  that play no sound drifted from 20 to 39 ms between runs on the same build.
  No claim of improved frame times is made from these numbers.
- **What is verified.** The deterministic reduction in platform work.
- **No 60 FPS claim.** None is made: the emulator's raster floor is about
  15 ms.
- **Next measurement.** The OPPO A72 in profile mode is the next one, using the
  command in §5.

## 4. Gates

| Check | Result |
|---|---|
| `dart format --set-exit-if-changed .` | ✅ |
| `flutter analyze` | ✅ No issues found |
| `flutter test --coverage` | ✅ 688 tests; `lib/` 95.9 %, `lib/game/` 98.4 %, `lib/services` 95.1 % |
| Integration (emulator, profile, test id) | ✅ `phase5_5_perf_test` × 3 runs |

## 5. Device safety

**Test app id.** `-P snapTestId=true` builds `com.elevateurbox.snapcircuit.test`
("SNAP CIRCUIT TEST"), which installs beside the owner's game.

**Uninstall hazard.** `flutter drive` stops and **uninstalls the base id
`com.elevateurbox.snapcircuit`** after a run, even for a suffixed build. The
emulator log shows the attempt; it failed only because the base app was
absent. On the owner's phone, every run must therefore be:

```bash
flutter drive --profile -P snapTestId=true --keep-app-running -d 97dc1f89 \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/phase5_5_perf_test.dart
```

## 6. Known limitations

- Physical-device frame timing is still pending, both before and after the
  change.
- Both the audible-sound and haptic paths on hardware are unverified this
  session.
- Hint can take up to the 40 000-node solve on the largest boards. The button
  shows a working state and ignores repeat taps meanwhile.
- iOS is not built (Windows host).
