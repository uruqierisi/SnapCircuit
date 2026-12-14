# SNAP CIRCUIT — Game Design Document

_Version 1.0 · adopted 2026-12-12 (D-032) · authoritative source: the owner's
"Master Development Prompt" v1.0. This file is the project's single source of
truth for gameplay, economy and feature rules. Section numbers in brackets
(`[GDD §n]`) refer to the original prompt. Technical realisation:
`TECHNICAL_DESIGN_DOCUMENT.md`. Visual rules: `DESIGN_SYSTEM.md`,
`BRAND_GUIDELINES.md`._

**All numeric balancing values in this document are provisional defaults**
(owner-approved for implementation and playtesting, not commercially validated).
In code they live only in versioned config (`EconomyConfig`, level data), never
in widgets.

## 1. Product

| Item | Value |
|---|---|
| Name / developer | SNAP CIRCUIT by **ElevateUrBox** (https://elevateurbox.com) |
| Attribution | **Created by elevateurbox.com**: studio intro at launch (not the Home hub, D-060), Settings → About (clickable link), credits, marketing, store, website |
| Genre / audience | Premium electrical circuit logic puzzle, 13+ and adults |
| Platforms | Android + iOS, portrait-first, adaptive on large screens |
| Business model | Free-to-play; optional rewarded ads and rate-limited interstitials; **no IAP** without separate approval |
| Connectivity | Internet required to play (D-067); saves and lives regeneration stay local |
| Launch content | 10,000-level campaign (the original 100 plus 9,900 generated, D-070), daily challenge, daily rewards, device collection |

Emotional core: **understand → rotate → connect → watch electricity flow →
activate devices → win → reward.** Difficulty comes from the puzzle itself,
never from unfair levels, misleading visuals, forced ads or timers. There is
**no countdown timer** in the campaign. A typical level takes 20 s to a few minutes.

## 2. Core loop [§7]

Launch → continue at current level → read board (sources, receivers) → rotate
tiles → connectivity updates live → receivers activate → all required receivers
powered → stars + coins → next level unlocked → continue or map.

## 3. Board [§8]

- Square boards 3×3 … 7×7 in the campaign. The engine supports any rectangular size.
- About 90 % of available width; tiles always square; layout accounts for safe areas, HUD and toolbar.
- Coordinates: `(row, col)`, row 0 at the top. Directions **N=1, E=2, S=4, W=8** (bitmask).
- Logical orientation (quarter turns, integer) is the source of truth. Visual rotation is animation only.
- **Sources and receivers sit outside the grid**, attached to a boundary cell and facing it (V5 layout). Interior terminals are not used in v1.

## 4. Tiles [§9]

| Type | Ports (orientation 0) | Distinct orientations | Rotation |
|---|---|---|---|
| Straight | N+S | 2 | 90° clockwise per tap |
| Corner | N+E | 4 | 90° clockwise per tap |
| T-junction | N+E+S | 4 | introduced gradually |
| Cross | N+E+S+W (one junction) | 1 | tap costs **no move**; subtle "no rotation needed" feedback |
| Empty / blocked | none | 1 | cannot conduct; tap does nothing |
| Locked (flag on any type) | unchanged | — | tap never rotates and never costs a move; clear lock visual in both themes |

Independent crossing channels on a cross tile are **not** part of v1.

## 5. Rotation rules [§10]

A valid tap performs, atomically: check that gameplay is active, the tile is
rotatable, and a move or armed Free Turn is available → compute the next logical
orientation → record history → apply the move cost → recompute connectivity →
(render) animate → evaluate **win first**, then out-of-moves.

- One tap = at most one move. Gesture duplicates are ignored.
- Input during animation: logical state updates immediately. Each tile's visual
  catches up through a per-tile rotation queue. Other tiles stay interactive.
  The board is never frozen longer than needed (TDD §5).

## 6. Connectivity [§11]

- Neighbours connect only through **reciprocal** ports (A east ↔ B west).
- No jumps across empty cells. Mismatched ports don't conduct.
- Graph traversal with visited-set (cycles safe). Handles branches, T, cross, multiple sources and receivers, and locked tiles.
- A source feeds its cell only if the cell exposes a port toward the source's side. The same applies to receivers.
- Each connected component carries the **set of source channels** reaching it.
  A component with more than one channel is **shorted**. Channels never merge into a valid mixed solution.
- Channels are shown with **colour plus a shape symbol** (colour-blind safe).
  Early levels use a single channel. Multiple channels come only after a tutorial.

## 7. Receivers and win condition [§12–13]

Receiver kinds v1: **lamp, robot, fan, battery** (more added over the campaign).
A receiver has an id, kind, anchor, required channel, and a required/optional flag.

Receiver state (always derived from logical connectivity, never from animation):

| State | Meaning |
|---|---|
| unpowered | no compatible power reaches it |
| powered | its component carries **exactly** its channel |
| wrong channel | only other channels reach it |
| conflicted | its channel plus another (short circuit) |

**Win:** every *required* receiver is `powered` and every extra level objective
is met. Unpowered tiles and dangling ports do **not** block a win. **Any**
logically valid solution is accepted. The level is not compared to the
generator's solution. The final move may win, and win is always evaluated before
out-of-moves.

On win, in order: mark the attempt completed atomically, block further moves,
persist the completion and rewards, play effects, show victory.

## 8. Failure, retry, lives [§14, §18]

- Moves reach 0 without a win → **Out of Moves** dialog. Recovery options: Undo (if
  available), an eligible booster, +5 moves for coins, +5 moves via rewarded ad,
  retry, or map. Successful recovery continues the **same attempt**.
- The dialog alone never costs a life. A life is deducted only when a failed attempt is
  **finalised**, at most once per attempt (idempotent across taps, restarts, ad failures).
- Retry = a fresh attempt from the original level definition.
- **Lives:** max 5, start 5. **+1 every 3 min** (owner decision D-060; a full set
  from zero takes 15 min), computed from persisted timestamps
  (works offline and across restarts). Capped at 5. The timer doesn't accrue while full.
  Clock changes and corrupt timestamps are handled defensively (TDD §8). Clock
  tampering can't be fully prevented offline, so we don't claim it can.
- Starting a level costs nothing. Winning costs nothing. Leaving before any
  meaningful action costs nothing. Abandoning after meaningful play counts as a
  failure, and the pause dialog warns first. A crash or backgrounding never costs a
  life: the attempt is persisted and resumable.
- At 0 lives: countdown to the next heart, menus/settings/collection still
  usable, optional ad for 1 life, coin refill (150). Never a forced purchase.

## 9. Campaign: 100 levels [§15–16]

| Levels | Board | Difficulty | Required receivers |
|---|---|---|---|
| 1–5 | 3×3 | Tutorial | 1 |
| 6–10 | 3×3 | Easy | 1–2 |
| 11–20 | 4×4 | Easy–Medium | 1–2 |
| 21–35 | 4×4 | Medium | 2–3 |
| 36–50 | 5×5 | Medium–Hard | 2–4 |
| 51–70 | 5×5 / 6×6 | Hard | 3–4 |
| 71–90 | 6×6 | Advanced | 3–5 |
| 91–100 | 7×7 | Expert | 4–6 |

- Ranges are targets. Justified deviations are documented in `CAMPAIGN_VALIDATION_REPORT.md`.
- Tutorials (1–5) teach by doing: (1) rotate one straight, (2) corners, (3) a whole
  path, (4) a longer path, (5) a small free puzzle. One new concept at a time.
- Difficulty factors beyond size: required rotations, wrong initial orientations,
  branches, receivers, alternative solutions, locked tiles, channels, ambiguity,
  move slack, meaningful decisions, plausible dead ends. Insert easier
  "breather" levels after hard runs.
- **Hybrid creation:** levels 1–10 and milestones are handcrafted. The rest are
  seeded generated candidates, curated. All levels are deterministic and versioned. A retry
  never regenerates.
- **Generation:** solved configuration first (sources → receivers → paths →
  branches → masks → locks) → scramble eligible tiles → reject already-solved starts
  (except intentional tutorials) → solver-verify → difficulty estimate → move
  budget → accept or reject → export.
- **Solver:** finds a solution witness, detects unsolvable boards, and computes the
  rotation cost. That cost is labelled **proven minimum** only when the search proved it,
  otherwise **upper bound**. Hint and Shuffle use it at runtime. Search is bounded and never
  runs unbounded on the UI thread.
- **Level file** fields: id, schema version, generator version, seed, size, tiles
  (type, start orientation, locked), sources, receivers, move budget,
  difficulty, tutorial metadata, booster availability, star thresholds, optional
  objectives, solution witness, validation metadata. A developer command validates
  the whole campaign.


### 9.1 Extended campaign: levels 101–10,000 (Phase 16, D-070)

Levels 1–100 above are unchanged. The campaign continues to 10,000 levels
in 20 named worlds of 500 levels, each with 5 sectors of 100 and 10-level
checkpoints. Details are in `CAMPAIGN_GENERATION_10000.md` and
`CAMPAIGN_WORLD_PROGRESSION.md`.

| Levels | Tier | Character |
|---|---|---|
| 101–500 | Intermediate | 3×3 breathers to 7×7 in expert and milestone waves |
| 501–1,000 | Advanced | Same sizes, higher pressure: more receivers, channels and cost |
| 1,001–2,500 | Complex | 7×7 also in challenging and hard waves; crossings on 4×4; boards of 5×5 or smaller need 2+ receivers |
| 2,501–5,000 | Expert | Pressure keeps rising per tier |
| 5,001–7,500 | Master | Pressure keeps rising per tier |
| 7,501–10,000 | Endgame | Highest pressure |

Pressure = 0.45 × tier position + 0.55 × wave weight. It sets receivers,
channels and where the solution cost sits in the board's band (3×3 3–9,
4×4 5–14, 5×5 8–20, 6×6 12–28, 7×7 18–32 taps). Measured distributions:
`CAMPAIGN_DIFFICULTY_DISTRIBUTION.md`.

- **Wave** of 10 levels by the last digit: relaxed (1–2), standard
  (3–5), challenging (6–7), hard (8), expert (9), milestone (0). Each
  sector opens with a small-board breather.
- Boards stay 3×3–7×7, chosen by wave, never enlarged by level number
  alone. Difficulty comes from receivers, channels, crossings and
  solution cost.
- Every level can be won without boosters with stars reachable: the
  stored solution fits the move budget, which comes from the same rules
  as levels 1–100.
- No level repeats another, up to rotation, reflection, channel
  relabelling and decoy tiles.
- Milestones: sector and world unlocks, landmarks at 1,000 / 2,500 /
  5,000 / 7,500 completed, campaign complete at 10,000. Each is shown
  once and pays no coins (§ milestones, D-065).

## 10. Moves and stars [§17]

- Move budget = verified solution cost + slack: tutorial ≈ +6, easy ≈ +5,
  medium ≈ +4, hard ≈ +3, expert ≈ +2–3.
- Stars: 3 = within the 3-star threshold, 2 = within the 2-star threshold, 1 = any win.
  Thresholds are stored per level. **Boosters don't reduce stars.** Best stars persist, and
  a replay never lowers them.
- Budgets rest on a proven optimum where one exists. Phase 17 (P9,
  D-073) corrected 57 later levels whose stored solution was longer than
  their proven optimum: same puzzle, new budget and thresholds. A saved
  attempt keeps the budget it started with.

## 11. Economy [§19]

| Item | Coins |
|---|---:|
| Starting balance | 200 |
| First completion 1★ / 2★ / 3★ | 20 / 30 / 40 |
| Each extra star gained on replay | 10 |
| Hammer | 80 |
| Hint | 40 |
| Extra Undo (after 3 free per attempt) | 15 |
| Extra Shuffle (after 1 free per attempt) | 50 |
| Free Turn | 25 |
| +5 moves | 75 |
| Refill lives | 150 |
| Rewarded-ad coin reward | 30 |
| Daily challenge first win | 60 |

Every transaction has a stable id, reason, timestamp and amount. It applies
**exactly once**, never drives a balance negative, and persists atomically with
the game state it belongs to. A replay grants only the star *difference*. Coins
are virtual and non-transferable.

## 12. Boosters [§20]

Unlock levels (provisional): **Undo 3 · Hint 5 · Free Turn 8 · Hammer 12 ·
Shuffle 15**, each with a short contextual tutorial. All boosters share these rules:
- They are charged only after a successful application.
- They never charge when no useful action exists.
- They are atomic, persisted, and safe against double taps, interruption, and a win
  or loss mid-use.

| Booster | Behaviour |
|---|---|
| **Hammer** | Arm, then pick an eligible (unlocked, rotatable, currently wrong) tile. It snaps to its orientation in a solution from the **current** board. No move cost. No topology change. Locked tiles are ineligible |
| **Hint** | Highlight one tile that must rotate in a valid solution from the current board, and show the turn count/direction. Does not rotate. No move cost. Never misleading |
| **Undo** | Reverts the latest manual rotation and refunds its move if it cost one. 3 free per attempt, then 15 coins. Not after a win. Booster actions (Hammer, Shuffle) are **history barriers**: Undo can't cross them, and paid transactions are never refunded |
| **Shuffle** | Re-orients eligible unlocked tiles into a different, **solver-verified solvable** configuration within the remaining moves. Preserves topology, locks, terminals and objectives. Never solves the level. Never changes the move budget. Clears move history. Cancels free of charge if no candidate is found. 1 free per attempt, then 50 coins |
| **Free Turn** | Arm (cancellable), and the next valid rotation costs no move. Consumed only by a successful rotation. Taps on locked or invalid tiles don't consume it. The armed state survives interruption |

Booster inventory (from daily rewards) is used before coins.

## 13. Device collection [§21]

Ten devices, unlocked at campaign milestones: Basic Lamp, Mini Robot, Cooling
Fan, Energy Battery, Neon Lamp, Industrial Fan, Power Cell, Advanced Robot,
Energy Generator, Circuit Core. Each has a name, original illustration,
locked/unlocked state, unlock requirement, description and animation preview.
It is cosmetic progression only. No pay-to-win.

## 14. Daily rewards and daily challenge [§22–23]

- **Daily rewards**, 7-step cycle: 30 coins · 40 coins · 1 Hint · 60 coins · 1 Free
  Turn · 1 Hammer · 100 coins. One claim per local calendar day. A missed day does **not**
  reset progress (forgiving). No ad needed. An optional ad bonus is clearly disclosed.
- **Daily challenge:** one deterministic puzzle per local date (date seed +
  versioned generator). It is solver-validated, offline, separate from campaign
  progress, and rewards 60 coins once. If generation fails, a deterministic
  pick comes from a validated fallback pool. No pressure countdowns.
  - It is free to play: starting needs no life, and losing costs none.
  - Boosters follow the player's campaign unlocks.
  - Replays the same day are allowed and pay nothing (Phase 9, D-061).
- **Voltage Streak** (Phase 9, D-061): a non-punitive streak.
  - Each day with a daily claim or a challenge win lights a bolt.
  - The bolts count only the last 7 days, so an absence never "breaks"
    anything: lit bolts age out, and the next active day lights one again.
  - Lighting all 7 pays a 50-coin Full Voltage bonus, at most once per 7 days.
  - No reminders, no countdowns, no loss messaging.

### 14a. Power events and Energy Crates (Phase 10, D-063)

All events come from a deterministic local calendar. They work offline, and
every device shows the same events on the same date. There is never a popup:
Home shows an EVENTS button only while something is running.

- **Power Reactor**, every week from Monday to Sunday. Each star from a win
  charges it.
  - Milestones at 8, 20, 36 and 56 charge.
  - The crates hold 40 coins · 40 coins + Hint · Free Turn + Undo · 120
    coins + Hammer.
- **Challenges**: one runs at a time, each for 3 days, in this rotation:
  - **Circuit Completion:** win levels; milestones at 4 and 10.
  - **Energy Collection:** coins from wins; milestones at 80 and 200.
  - **Perfect Circuit:** 3-star wins; milestones at 2 and 6.
  - **Sector Milestone:** first-time clears; milestones at 2 and 5. It is
    only shown while uncleared levels remain.

  Each challenge pays a Spark crate (30 coins), then a Charge crate (40 coins
  and a booster).
- **Energy Crates** have fixed contents that are shown before opening. They
  are never random and never sold. A booster over the 99 cap is paid as its
  coin price.
- **Expiry is never a loss.** Crates can still be opened for 2 days after an
  event ends. After that, every reached crate is delivered automatically.
- **Eligibility:** the Reactor from level 2, challenges from level 3.
- **Not built:** paid activation (no store product or approved price exists).

### 14b. Milestone celebrations (Phase 11.5, D-065)

New devices, new campaign sectors, completed power events and the finished
campaign each get a one-time celebration after the victory, or on Home if
one is still waiting.

- **Device:** NEW DEVICE UNLOCKED. The real artwork starts dark and is
  energised, with the device's name, its flavour text, collection progress,
  CONTINUE and VIEW COLLECTION.
- **Sector:** SECTOR UNLOCKED. The sector's name and level range, and the
  power network with the new sector switching on. ENTER SECTOR.
- **Simultaneous unlocks** play in order (device, then sector), marked
  "1 OF 2".
- **Behaviour:**
  - shown once, never on replays and never during play;
  - a tap skips the animation, and reduced motion shows it complete;
  - no rewards attached.

### 14c. Internet connection (D-067)

Playing needs an internet connection: starting, continuing or retrying a
level, the daily challenge, and opening event crates.

- **At launch.** If the game is offline, the CONNECTION LOST overlay
  appears over Home. CLOSE lets the player browse.
- **During a level.**
  - Short drops are tolerated for 5 s.
  - After that, the level pauses behind the overlay. The attempt is kept
    exactly as it was: no life, move, coin or booster is lost.
  - CONTINUE becomes available as soon as the connection returns; HOME
    keeps the attempt for later.
- **What stays local.** Lives keep regenerating with time, online or not.
- **Ads.** A missing ad is never treated as a connection problem.

## 15. Screens [§24]

Cinematic startup (D-062): the studio title with the website, circuit traces and
the logo reveal on navy, then a fade into Home. There is no artificial delay
and no white frame · Home hub (illustrated power laboratory that grows with progress, profile,
Play with the real level, hearts with countdown, coins, sector progress, daily
reward, daily challenge, events, settings; no attribution) · Level map (one 100-level sector at a time with a world picker, lazy,
auto-scroll to current, stars, milestones, replay) · Gameplay (level, moves,
hearts, coins, pause, objectives, board, terminals, 5-booster bar) · Pause
(resume, restart, settings, map, with a life-loss warning) · Out of Moves · Heart
loss / Retry · Victory (stars, coins, devices, milestones, next, replay, map,
optional ad bonus; rewards already persisted) · Daily rewards · Daily challenge
· Collection · Settings (Light/Dark/System, music, SFX, volumes, haptics,
reduced motion, privacy, About, Credits, Licences, version) · About/Credits
(identity, attribution, link, version, licences, asset credits).

## 16. Monetization [§33]

> **Status (D-068).** Live advertising is deferred pending the owner's
> provider choice and publisher eligibility. Release builds show no ad
> actions. The approved variable interstitial policy for later is recorded
> in D-068.

- **Rewarded (voluntary):** +5 moves, +1 life, bonus coins, victory bonus, daily
  bonus. The reward is stated before watching and granted only on the verified reward
  callback, exactly once. Unavailable, failed or offline ads are hidden or disabled,
  never blocking.
- **Interstitial:** only after a completed level, before the next one. Never during
  play, boosters, startup, tutorials, or right after a life loss or a rewarded ad. Rules:
  none in levels 1–10, ≤ 1 per 3 completions, ≥ 180 s apart, configurable
  session cap, skipped if not loaded.
- No banners over gameplay. **Test ad identifiers only.** Production ad accounts, IDs
  and consent configuration are a release gate that needs owner approval.
- 13+ audience: non-personalised ads unless valid consent and age rules allow
  otherwise. No deceptive age gates. No unnecessary personal data.

- **Implementation (Phase 11, D-064).** The rules and placements are built
  behind `AdService`, but no ad SDK is integrated, so release builds show no
  ads.
  - **Watch & Earn:** up to 3 voluntary ads a day, paying 30 coins, 30 coins,
    then a Hint.
  - **Out of Moves:** an ad for +5 moves.
  - **Out of Lives:** an ad for +1 life.
  - **Interstitials:** only on NEXT after a campaign win, with the pacing
    above plus none within 120 s of launch or of a rewarded ad, and a
    session cap of 4.
  - **Development:** a labelled dev fake exists in debug builds only.

## 17. Retention and analytics [§34–35]

Retention comes from good puzzles, progression, the daily features, the collection and
star replay. **No** dark patterns, punitive streaks, fake countdowns, gambling
mechanics or push notifications in v1. Analytics is an abstraction with a no-op
default. The events are listed in GDD §35. A production provider needs a privacy review.

### 17.1 Phase 17 retention systems (D-072)

All values are provisional versioned config. Every reward is saved before
it is shown and paid exactly once.

- **Journey Rewards.** A node every 10 levels (10 coins); every 50 a
  booster (+10 coins); every 100 60 coins + Hint; every 500 150 coins +
  Hammer + Free Turn. Claimed from the Journey screen or the Home card. An
  upgraded save gets no rewards for levels already passed.
- **Daily Power Spin.** One free spin per local day on eight published
  sections (odds shown in the sheet). No stake, purchase or ad. The result
  is drawn and saved before the wheel turns; a clock moved back grants
  nothing.
- **Expanded Device Universe.** Twenty devices, one per world, collected at
  level `500·w + 250`; visual variants of the four receiver kinds, so rules,
  levels and budgets do not change. Album shows NEW until a card is opened.
- **Victory prestige.** Advanced-class levels show HARD LEVEL, expert-class
  SUPER HARD LEVEL. Presentation only.
- **Power Deals.** Limited-time coin bundles on fixed three-day windows,
  store price only, no invented discounts; real-money, so test store only
  until production IAP is approved.
- **Looks (cosmetics, D-073).** 48 coin-only items in five one-slot
  categories: profile frames (10 × 500, level 20), energy palettes (8 × 800,
  level 50), board themes (6 × 1,500, level 100), victory effects (4 ×
  2,500, level 250) and world skins (20 × 5,000, on reaching the world).
  Bought once, equipped and unequipped freely; no randomness, no real
  money, no advantage. Looks restyle materials and reorder the same six
  accessible channel colours; shapes, symbols, rules and rewards never
  change.
- **Achievements (D-073).** Eight achievements with bronze, silver and
  gold goals (levels, 3-star levels, stars, devices, emblems, wins, Power
  Spins, looks owned), derived from the save. No rewards attached; they
  are recognition only. Lifetime counters start from the version that
  introduced them and the Profile says so.

## 18. Accessibility, performance, platforms [§38–40]

60 fps target, measured not assumed. Solver work off the UI thread. Adaptive
layout when Android 16+ ignores the portrait lock (U-3). WCAG AA contrast.
48 dp controls. Screen-reader semantics for tiles (position, type, orientation,
lock, power), moves and objectives. Reduced motion supported. Colour-independent
channels. No accessibility or iOS claims without real validation.

## 19. Known differences from the V5 references

| V5 shows | GDD rule (wins) |
|---|---|
| Undo/Shuffle with ∞ supply | Limited: 3 free Undo, 1 free Shuffle per attempt, then coins |
| "SCORE" counter in the tools bar | No score system. Stars and coins only |
| Per-tile decorative colours (green/yellow/red/violet tiles) | Tile colour is decorative. **Channel** identity is shown on sources, receivers and powered conduits with colour + symbol. Light-theme conduit contrast must pass 3:1 (U-4) |
| Level 100 on a 6×6 board | Levels 91–100 are 7×7 |
| Unity rendering | Flutter + Flame, original artwork |
