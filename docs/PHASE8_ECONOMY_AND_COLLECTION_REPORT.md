# Phase 8 — Economy, Energy Store, Profile and Collection

_2026-12-13 · branch `feature/post-5.5-commercial-development` · decision D-059_

## 1. Summary

| Item | Status |
|---|---|
| Economy audit and simulation tool | **Fully implemented, verified** (deterministic tool, 5 tests, generated report) |
| Energy Store (coin boosters and lives refill; real money disabled) | **Fully implemented, verified** (domain tests, widget tests, emulator captures light and dark) |
| Player Profile (badge, rank, lifetime numbers; save v3) | **Fully implemented, verified** (domain, codec, migration and widget tests; emulator captures) |
| Device Collection completion | **Fully implemented, verified** (locked detail, badge action, meter; emulator captures) |
| Real-money purchases | **Not started, by design**: Phase 12 builds sandbox-only infrastructure |
| Physical-device review | **Hardware verification pending** (OPPO not connected) |

Gates: `dart format` clean, `flutter analyze` no issues, **722 tests pass**
(698 → 722), `lib/` line coverage **95.9 %**. Every new file is at or above
89 % (`sig_store_screen.dart` is the lowest, at 89.1 %;
`player_store.dart` is at 100 %).

## 2. Economy audit

**Tool.** `dart run tool/simulate_economy.dart [--runs N] [--report path]`.
- It plays four player archetypes through the real 100-level campaign under
  `EconomyConfig.standard`:
  - expert who never buys;
  - average;
  - booster lover;
  - struggling player.
- **Rules it uses.**
  - Free allowances.
  - Booster unlock levels.
  - Prices.
  - First-win rewards by stars.
  - +5 moves.
  - Lives with 30-minute regeneration, and refills.
- **What is modelled.** Puzzle success and stars are probabilities per
  difficulty. The report says so, and **is not player data**.
- **Determinism.** It is deterministic per seed (tested), and it is not
  shipped in the app.

**Findings** (200 runs per archetype, `docs/ECONOMY_SIMULATION_REPORT.md`):

| Archetype | Coins at L100 (mean) | Wanted a booster but could not pay | Refills bought |
|---|--:|--:|--:|
| Expert, no boosters | 3898 | 0 % | 0 |
| Average | 1768 | 0 % | 0 |
| Booster lover | 142 | 3 % | 0.3 |
| Struggling | 112 | 5 % | 1.8 |

- **No soft lock.** No archetype is starved of boosters. Heavy spenders drift
  down after level 40 but stay solvent, because the campaign's own rewards
  fund them.
- **Coins pile up for players who don't spend.** Before Phase 8, an expert had
  no use for about 3,900 coins. The Energy Store is the sink: it lets savers
  stock up between levels.
- **GDD §11 prices stay unchanged.** Nothing in the audit justifies a change
  to the core rules. Pack prices are the only new numbers. They are
  provisional config, 9–13 % below in-level prices, so a pack is never a
  cheaper path to power than buying the same uses in a level, beyond a small
  bulk discount (a test pins every pack within 20 %).

**Limitation.** Daily rewards and challenges (Phase 9) are not yet in the
default run. The simulator already accepts them (`dailyRewards`,
`dailyChallengeWinRate`), and Phase 9 will re-run the audit with them.

## 3. Energy Store

- **Where.** A **STORE** tab, first in the hub bar (D-058 order).
- **Lives refill.**
  - Costs 150.
  - Refused while full, after counting regenerated lives.
- **Packs.** One per booster: 3 Undo 40 · 3 Hint 105 · 3 Free Turn 65 ·
  2 Hammer 145 · 2 Shuffle 90.
  - A pack shows "Unlocks at level n" until its booster unlocks.
  - A full bag (99) refuses a pack that would overflow it.
- **Confirming.** Every purchase opens a confirm sheet with the price and the
  balance after. Cancel charges nothing (widget test).
- **Atomic purchase.** Coins, inventory and counters change in one
  `PlayerState`.
  - Transaction id: `store:<item>:<n>`.
  - The state is saved **before** the UI shows it, through
    `PlayerController.command`.
  - The purchase count numbers the id, so a retried command can never apply
    twice.
- **Using bought boosters.** They are spent before coins in a level. This is
  the existing payment order, now covered by a test.
- **No real money.** No real-money item, currency price or disabled
  "coming soon" offer anywhere. Footer: "No real-money purchases in this
  version."

## 4. Player Profile

- **Opening it.** From the badge button in the Home top bar.
- **Rank card.**
  - The badge device.
  - An original rank title from total stars.
  - Progress to the next rank, e.g. "1 star to Engineer" (singular handled).
- **Campaign figures.**
  - Levels.
  - Stars.
  - Three-star levels.
  - Devices.
- **Lifetime figures.**
  - Wins.
  - Lives lost.
  - Boosters used.
  - Store purchases.
  - Coins earned and spent.
- **How the counters stay correct.** They update in the same state change as
  their event:
  - settle win or failure;
  - booster charge;
  - +5 moves;
  - purchase.

  So they can never disagree with the wallet.
- **Save v3.** The `profile` object is strict to decode, and errors are
  reported at `save.profile`.
  - The v2 → v3 migration starts counters at zero.
  - The UI says "Lifetime numbers count from this version on" instead of
    inventing history.
  - The committed fixtures `v2_inventory_mid_attempt.json` and
    `v3_profile_mid_attempt.json` both round-trip.
- **No personal data.** No name or identifier is stored.

## 5. Device Collection completion

GDD §13 lists what each device needs: a name, an illustration, a locked or
unlocked state, the requirement, a description and an animation preview. All
six are now reachable for **every** device.
- **Locked devices** open a detail with:
  - a dark silhouette;
  - "COMPLETE LEVEL n TO COLLECT";
  - the description and board states.
- **Collected devices** offer "USE AS BADGE". The button turns into "YOUR
  PROFILE BADGE" once chosen.
- **Collection meter.** "COLLECTION COMPLETE · EVERY DEVICE IS POWERED" at
  10/10.
- **Fixed regression (found in this review).** The device detail route had no
  `Material` ancestor, so its text drew Flutter's yellow debug underlines.
  - This was visible in the Phase 5.5 and Phase 7 captures, and missed in
    those reviews.
  - The page now provides a transparent `Material`.
  - A widget test asserts it.
  - Recaptured: the yellow pixel count is 0 in all four detail captures.

## 6. Evidence

`build/evidence/phase8/screens/`: 38 emulator captures (`Pixel_10_API_37` AVD, debug
build, test app id `com.elevateurbox.snapcircuit.test`), light and dark. New
captures include:
- `06b_store`;
- `06c_store_confirm`;
- `06d_profile`;
- `05b_device_locked`;
- `05_device_detail` (with the badge action);
- `02_menu` (profile button).

The Phase 5.5 captures were backed up and restored unchanged.

## 7. Files

- **Domain (pure).**
  - `game/progression/player_profile.dart`;
  - `game/progression/player_store.dart`;
  - `EconomyConfig.storePacks` / `StorePack`;
  - `CoinReason.storePurchase`;
  - `PlayerRejection.inventoryFull`, `livesFull`, `badgeLocked`;
  - `ProgressView.perfectLevels`;
  - save v3 (`save_codec`, `save_migrations`).
- **App.**
  - `features/store/` (`sig_store`, `sig_store_screen`, `sig_confirm_sheet`);
  - `features/profile/` (`sig_profile`, `sig_profile_screen`);
  - `SigHubTab.store`;
  - `PlayerController.command`;
  - collection and detail updates.
- **Tool.**
  - `tool/simulate_economy.dart`;
  - `tool/economy/economy_simulator.dart`;
  - `tool/economy/economy_report.dart`.
- **Tests.**
  - `test/game/progression/player_store_test.dart`;
  - `test/tool/economy_simulator_test.dart`;
  - `test/features/store/sig_store_test.dart`;
  - save codec and migration tests updated.

## 8. Not done / pending

- **Hardware review.** Store, profile and collection on the OPPO A72 are
  queued; the phone is not connected.
- **Final copy.** Pack prices and rank names are provisional and await the
  owner's final say. They are config and enum values only.
