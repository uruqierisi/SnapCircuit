# Phase 13: Analytics and Retention Measurement (D-069)

_2026-12-13 · branch `feature/post-5.5-commercial-development`_

## 1. Status

The measurement architecture is complete, with **no external
telemetry**:

- release builds record nothing (`NoAnalytics`);
- debug builds keep a bounded in-memory log (`LocalDiagnostics`, 200
  events) that is never written to disk or sent;
- no identifier, advertising ID, location or device information exists.

No analytics data was collected or fabricated.

## 2. Architecture

| Part | File | Role |
|---|---|---|
| Event | `lib/game/analytics/analytics_event.dart` | Snake_case name plus int, bool or token params; anything else is refused |
| Tracker | `lib/game/analytics/analytics_tracker.dart` | Pure; derives events from saved-state transitions |
| Sinks | `lib/services/analytics/analytics_sink.dart` | `AnalyticsSink` interface, `NoAnalytics`, `LocalDiagnostics` |
| Wiring | `lib/features/analytics/analytics_providers.dart` | `analyticsProvider`; observer of the player state and app lifecycle; `track()` helper |

## 3. Events

| Event | Params | Source |
|---|---|---|
| `app_launch` | none | Observer start |
| `session_end` | `seconds` | App hidden |
| `level_start` | `level`, `move_budget`, `retry` | New attempt saved |
| `level_complete` | `level`, `moves_used`, `stars`, `move_budget`, `boosters_used` | Won attempt settled |
| `level_fail` / `level_quit` | `level`, `moves_used` | Lost or abandoned attempt |
| `booster_used` | `level`, `count` | Booster counter rose |
| `reward_claim` | `kind` | Daily reward claimed |
| `daily_challenge_complete` | none | Challenge win counted |
| `event_crate_open` | `event`, `count` | Event milestone claimed |
| `purchase_state` | `product`, `state` | Purchase flow outcome |
| `purchase_delivered` / `purchase_restored` | `count` | Ledger growth |
| `ad_offer_accepted` / `ad_result` | `kind`, `completed` | Rewarded flow (ads deferred, D-068) |
| `connection_lost` / `connection_restored` | `offline_seconds` | Connectivity monitor |
| `app_error` | `kind` | Framework or gameplay error, no message |

## 4. Proposed measurements

Computable once an approved provider exists:

| Metric | Derived from |
|---|---|
| Day 1, Day 7 and Day 30 retention | `app_launch` per install-day cohort. Needs a pseudonymous install id, which needs owner approval |
| Level completion and failure rate | `level_complete` and `level_fail` per `level_start`, per level |
| Retries per level | `level_start` with `retry=true` |
| Session duration | `session_end.seconds` |
| Booster usage | `booster_used` and `level_complete.boosters_used` |
| Rewarded-ad opt-in rate | `ad_offer_accepted` per offer (when ads resume) |
| Revenue per active user | `purchase_delivered` with store revenue (when IAP is live) |
| Connectivity friction | `connection_lost` count and `offline_seconds` |

## 5. Verification

- `test/game/analytics/analytics_test.dart`:
  - unsafe values are refused;
  - start, win, quit and retry are told apart;
  - daily ids are anonymised;
  - rewards and purchases are derived from the saved state;
  - the diagnostics window stays bounded.
- `test/features/analytics/analytics_observer_test.dart`: the real app
  records `app_launch` and `level_start` for a played level.

## 6. Owner actions before external analytics

Choose a provider. Approve a pseudonymous install id, the privacy
policy and the Play data-safety and App Store privacy labels. Then add an
`AnalyticsSink` adapter.
