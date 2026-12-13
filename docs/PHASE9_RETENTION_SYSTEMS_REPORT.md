# Phase 9: Daily Rewards, Daily Challenge, Voltage Streak

_Branch `feature/post-5.5-commercial-development`, 2026-12-13. Decision
D-061. Rules: GDD §14 and §17._

## 1. What shipped

| System | Rule | Where |
|---|---|---|
| Daily reward | A 7-step cycle (30 · 40 · Hint · 60 · Free Turn · Hammer · 100), with one claim per local day. A missed day never resets the cycle. | `EconomyConfig.dailyRewards`, `PlayerDaily.claimDaily` |
| Voltage Streak | Active days (a claim or a challenge win) in the last 7 light bolts. Seven lit bolts pay +50, at most once per window. Absence only lets bolts age out. | `DailyState.voltage`, `PlayerDaily._voltageBonus` |
| Daily challenge | One solver-verified puzzle per date, the same on every device. It is free (no life needed or lost). The first win of the day pays +60, and replays pay nothing. Campaign progress is untouched. | `lib/game/daily/daily_challenge.dart`, `PlayerState.settle` |
| Save v4 | A `daily` section, and the v3 → v4 migration. | `save_migrations.dart`, fixture `v4_daily_mid_attempt.json` |
| Home entry points | The DAILY and CHALLENGE round buttons over the lab, a Voltage chip, and dots for what is waiting. | `lib/features/daily/` |

## 2. Design choices (D-061)

- **The challenge is free.** The challenge is a once-a-day bonus. If it cost
  lives, the daily feature would become pressure, which GDD §17 forbids.
- **The streak forgives.** A consecutive-day streak that resets to zero was
  rejected because it is punitive. The rolling window rewards regular play
  but never takes anything away.
- **Determinism.**
  - The date seed folds in `DailyChallenge.version` and
    `LevelGenerator.version`.
  - Up to 8 candidates, each verified by the solver with a 60 000-node
    budget.
  - Otherwise a campaign level from 21 to 80, picked by date.
  - Tests show at least 12 of 14 consecutive days generate, and the puzzle is
    identical on rebuild.
- **Resume.**
  - The challenge id is `daily-yyyy-mm-dd`.
  - The save codec rebuilds the puzzle from the date, so an attempt saved
    before midnight resumes the next day.
  - Its reward is still paid only once, for its own date.
- **Off the UI thread.** Home starts building today's puzzle with `compute`
  as soon as it shows. The sheet shows a spinner until the puzzle is ready.

## 3. Economy re-audit

`dart run tool/simulate_economy.dart --report docs/ECONOMY_SIMULATION_REPORT.md`
now also simulates a daily claim on every play day (coin steps only, with the
Full Voltage bonus on day 7) and 60 % challenge wins.

| Archetype | Coins at L100, without dailies | Coins at L100, with dailies |
|---|--:|--:|
| Expert | 3897 | 4482 |
| Average | 1761 | 2782 |
| Booster lover | 145 | 470 |
| Struggling | 197 | 1779 |

- Struggling players gain most, because they play more calendar days. That
  is the intent of the forgiving rules.
- Steady players accumulate coins, because the store is the only sink.
- **Recommendation for Phase 11 (not applied):** add sinks (cosmetics, event
  entries) before adding more coin sources.

## 4. Tests

| Area | Tests |
|---|---|
| Rules | `test/game/progression/player_daily_test.dart`: the cycle; once per day; a missed day; the booster cap; a clock moved back; Voltage forgiveness and the bonus once per window; the challenge reward once; JSON round-trip and rejection; puzzle determinism and solver validity; the fallback; seed uniqueness |
| Challenge play | `test/game/progression/player_challenge_test.dart`: ids; a free start with 0 lives; a win paying once while the campaign is untouched; a free failure; booster unlocks; resume from a save |
| Save | v3 → v4 migration; the v4 fixture round-trip; an invalid `daily` reported at `save.daily` |
| UI | `test/features/daily/sig_daily_test.dart`: claim from Home (saved, no second claim); the challenge played to victory through the gameplay screen (+60 coins, DONE returns Home); both sheets at 320×640 and 393×873 in Light and Dark |
| Device | `integration_test/phase9_daily_test.dart`, run on the OPPO A72; see §5 |

Suite: 770 tests pass (722 before the owner update); `flutter analyze`
clean; format clean.

## 5. Device evidence

`integration_test/phase9_daily_test.dart` passed on the OPPO A72 in Light
and Dark. It ran on the isolated test id with `--keep-app-running`, and the
owner's app and save were untouched. The test:

- seeds a mid-campaign player with two earlier claims;
- claims the Hint step through the sheet (Voltage 4/7);
- builds today's challenge off the UI thread, ready in 193 ms (Light) and
  91 ms (Dark);
- plays it through the real board;
- checks the +60 reward, that the campaign stays at level 30, and that DONE
  returns Home.

Dark captures are in `build/evidence/phase9/screens/` (gitignored). The Light
captures were lost to a report-data overwrite in the test, since fixed. They
will be re-captured when the phone reconnects; see
`docs/OWNER_UPDATE_PHASE8_REVIEW_REPORT.md` §3.

## 6. Limits and follow-ups

- **Midnight while on Home.** The day is read each time Home rebuilds. A
  player who leaves Home open across midnight sees the new day after the next
  rebuild, for example on a tab switch, a return from a level or a countdown
  tick.
- **Time zones.** Days follow the device's local date, as the GDD requires.
  Changing the clock forward can claim early. That is offline-first and
  accepted: there is no server time. Moving it back never pays twice.
- **The Events tab** arrives with Phase 10; the dailies live on Home until
  then.
