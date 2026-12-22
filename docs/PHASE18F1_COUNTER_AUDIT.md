# Phase 18F.1 — Global counter-consistency audit (§8)

Rule checked everywhere: a visible counter shows either the saved value
or a deliberate, documented **hold** of the value before a settlement
until its presentation lands. It never adds or subtracts an animation
offset to a value that may or may not have been saved yet (the retry
bug, G-04), and it never moves backwards.

## Method

1. Code search over `lib/` (excluding pure `lib/game/` rules) for
   `count/lives/balance/coins/hints/stars ± 1` and for every hold
   mechanism (`BalanceHold`, `_heldBalance`, `_shownCoins`,
   `RewardDelta.between`).
2. Each hit classified as snapshot-correct, hold, or offset (defect).
3. Widget tests where the behaviour is timing-sensitive; live emulator
   checks listed below.

## Findings

| Counter | Source of the shown value | Verdict |
|---|---|---|
| HUD hearts during retry | `RetryLifeDisplay` snapshot: before until the crack completes, then after | **Fixed** (was +1 offset on an unsaved count). `retry_life_counter_test` |
| Failure panel "Retry uses 1 life · N of 5 left" | snapshot `before`; `N = before − 1` | **Fixed** (showed "5 of 5"). Same test |
| `SigLifeRow` crack heart / semantics | `lives` = snapshot before, the last heart cracks | Correct |
| Victory coin counter | `BalanceHold` (`sig_gameplay_flow.dart`) until coins land | Correct (18F) |
| Power Spin meter | `_shownCoins` held, raised when the coins land | Correct (18F) |
| Journey header | `_heldBalance` until the claim presentation ends | Correct (18F F-21) |
| Store purchase | `RewardDelta.between(before, after)` drives the delivery; header reads the saved state | Correct |
| Events / crate claim | `RewardDelta.between` after `_payCrate`, then the cinematic | Correct in code; live claim check pending (§16) |
| Overcharge Hint (Option B) | Added in the win settlement save; victory shows "+1 HINT · N owned" from the saved inventory | Correct; tray after NEXT reads the saved count |
| Design lab (`lab_screen`, `lab_cards`, `sig_screen_state`) | preview-only arithmetic | Not production; `sig_screen_state` aligned with the fix |

No other offset pattern was found. Remaining live checks: crate claim
and the Home header after each reward screen (matrix CNT rows).
