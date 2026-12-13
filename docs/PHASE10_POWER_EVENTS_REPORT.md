# Phase 10: Power events, Power Reactor and Energy Crates

_2026-12-13, branch `feature/post-5.5-commercial-development`. Decision
D-063. The physical OPPO A72 was disconnected by the owner (laptop battery),
so device evidence comes from the Android emulator (Pixel 10, API 37)._

## 1. What was built

| Requirement (master prompt §12) | Implementation |
|---|---|
| 12.1 Configurable local event definitions: id, start, end, eligibility, metric, milestones, claim and completion status | `EventTemplate` (key, title, goal, metric, duration, milestones, eligibility), `ScheduledEvent` (start and end day, id), `EventsState` (progress and claimed milestones) |
| Deterministic, offline | Calendar computed from local day numbers; same events on every device on the same date |
| Accurate countdowns | Events end at local midnight. Text reads "5 DAYS LEFT", then "ENDS IN 3H 7M" on the last day (minutes rounded up) |
| Persistent progress | Save v5 `events` section, migration v4 → v5, committed fixture |
| Exactly-once claims | A transaction id per crate item; the claim is saved with the payment; repeated OPEN taps are ignored (tested) |
| Safe expiration | 2-day grace period to open crates, then automatic delivery and pruning; unknown ids are dropped |
| Versioned configuration | `EventConfig.version`; ids carry the template key and start day |
| 12.2 Power Reactor | Weekly, charged by the stars of each win. Shows charge, progress, upcoming milestones, available and claimed crates, and time left. No paid activation |
| 12.3 Energy Crates | Spark, Charge and Surge tiers with fixed contents listed before opening. Nothing random, nothing sold |
| 12.4 Additional events | Circuit Completion, Energy Collection, Perfect Circuit and Sector Milestone, all through **one** generic card |
| 12.5 Home Hub | An EVENTS button only while something is live, with a dot for a ready crate. No popups. Original painted reactor and crate art |

## 2. Balancing (provisional, `EventConfig.standard`)

| Event | Metric | Milestones and crates |
|---|---|---|
| Power Reactor (7 days) | Stars won | 8: 40 coins · 20: 40 coins + Hint · 36: Free Turn + Undo · 56: 120 coins + Hammer |
| Circuit Completion (3 days) | Wins | 4: 30 coins · 10: 40 coins + Shuffle |
| Energy Collection (3 days) | Coins from wins | 80: 30 coins · 200: 40 coins + Hint |
| Perfect Circuit (3 days) | 3-star wins | 2: 30 coins · 6: 40 coins + Free Turn |
| Sector Milestone (3 days) | First-time clears | 2: 30 coins · 5: 40 coins + Hammer |

A player who completes everything earns about **360 coins and 6 boosters a
week**:

- the Reactor gives 200 coins and 4 boosters;
- about 2.3 challenges give 163 coins and 2.3 boosters.

The 56-charge Reactor needs about 20 to 25 wins a week. Coins already
accumulate (see `ECONOMY_SIMULATION_REPORT.md`), so the owner should review
coin sinks together with Phase 11's rewarded-ad economy.

## 3. Verification

| Check | Result |
|---|---|
| `dart format`, `flutter analyze` | Clean / no issues |
| `flutter test` | **814 passed** (+35 this phase) |
| Unit tests (`test/game/events/`) | Schedule (Monday reactor, 3-day rotation, determinism, days before the anchor, id round-trip including negative days), milestone order, eligibility, every metric, capping, crate exactly-once, unreached, unknown and out-of-range crates refused, grace period, booster overflow paid as coins, auto-delivery once, unknown ids dropped, JSON |
| Settle integration | A win adds its stars in the same state; failure and abandon add nothing; settling also delivers expired crates; a second settle is refused |
| Save | v4 → v5 migration, v5 fixture round-trip, invalid `events` reported at `save.events` |
| Widget tests (`test/features/events/`) | No entry for new players; a crate opened from Home is paid once (double tap) and saved; a real level win charges the reactor in the saved file; expired crates are delivered on Home with a message; the sheets fit 320 × 640 and 393 × 873 in Light and Dark; countdown text |
| Emulator integration (`integration_test/phase10_events_test.dart`, isolated test id) | **Passed in both themes.** Home with EVENTS, then the sheet, then the crate (contents shown), opened and paid, then saved. A real level-30 win through board taps charged the reactor by its stars. 12 captures in `build/evidence/phase10/screens/`, contact sheet `build/evidence/phase10/p10_contact.png` |
| Visual review | Fixed: a 26 px overflow on 320 px screens (time label) and the opened crate lid crossing the sheet title |
| Physical OPPO A72 | **Queued** (phone disconnected) |

## 4. Known limitations

- Event timing follows the device clock and time zone. Moving the clock
  forward advances events; offline games cannot fully prevent this (GDD §6).
- Crate opening has a short scale pop. A richer opening sequence (sparks, lid
  physics) is optional polish for later.
