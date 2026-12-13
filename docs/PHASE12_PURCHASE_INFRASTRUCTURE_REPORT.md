# Phase 12: In-App Purchase Infrastructure (D-066)

_2026-12-13 · branch `feature/post-5.5-commercial-development`_

## 1. Status: infrastructure complete, no live store

Nothing can be bought in any build that could reach players:

- release builds get no store and no verifier, so nothing is offered and
  nothing can be delivered;
- no store products were created;
- no money moved;
- no billing permission or plugin was added.

The whole purchase lifecycle runs end to end in tests and against a
plainly labelled debug-only test store.

## 2. What was built

| Layer | Files | What it does |
|---|---|---|
| Rules (pure Dart) | `lib/game/purchases/`, `player_purchases.dart` | Catalog (what each product delivers, no prices), `VerifiedPurchase`, `PurchaseLedger` (delivered transactions, owned products), delivery and restore rules |
| Save | v8 (`purchases`) | Migration from v7 with an empty ledger; v8 fixture; invalid ledgers are refused |
| Services | `lib/services/purchases/` | `PurchaseService` (products with store prices, buy, unfinished, restore, finish), `PurchaseVerifier`, `NoPurchaseService` and `NoPurchaseVerifier` (release), `DevPurchaseService` and `SandboxPurchaseVerifier` (debug, `SNAP_DEV_IAP=true`) |
| Flow | `lib/features/purchases/purchase_flow.dart` | Verify, save the delivery, then acknowledge; deliver unfinished receipts; restore |
| UI | `sig_store_offers.dart`, Store screen | ENERGY PACKS with the store's localized prices, OWNED state, RESTORE PURCHASES. Hidden when no store exists. Test-store sheet labelled DEVELOPMENT TEST PURCHASE |
| Ads | `ad_flow.dart` | Remove Ads suppresses automatic interstitials; rewarded ads stay opt-in |

## 3. Requirement coverage

| Requirement | How |
|---|---|
| Store-provided localized prices | `StoreProduct.price` is shown verbatim; the catalog holds no prices |
| Product availability | Only products the store returns are listed; no store hides the section |
| Purchase lifecycle | `PurchasePaid`, `PurchasePending`, `PurchaseCancelled`, `PurchaseFailed` |
| Pending transactions | Delivered from `unfinished()` at launch and when the Store opens |
| Cancelled and failed purchases | Nothing changes ("Nothing was charged.") |
| Transaction deduplication | The ledger keeps every delivered transaction id; the wallet id is `iap:<tx>` |
| Restoration | Non-consumables only; idempotent ("Nothing to restore.") |
| Validated entitlements | Goods only for `Verified` receipts; rejected or unverifiable receipts are never acknowledged |
| Consumable vs non-consumable | `ProductKind`; only non-consumables become entitlements and are restored |
| Gameplay without a store | Unchanged. A store outage never blocks play; the internet requirement is D-067 |
| No client-side proof of payment | No boolean grants anything. Production needs server verification (§5) |

## 4. Verification

- `flutter test`: unit tests for delivery, deduplication, sandbox
  refusal, restore and the ledger round-trip; save v8 migration, fixture
  and invalid-input tests; store wiring and dev-store lifecycle tests.
- Widget tests through the real Store screen with a scripted store:
  - store hidden without a store;
  - verified delivery saved, then acknowledged;
  - a repeated callback pays nothing;
  - a pending payment delivered later;
  - an unverifiable payment not acknowledged;
  - cancellation and failure;
  - Remove Ads shown as OWNED;
  - restore on a new install.
- Remove Ads suppresses the interstitial at the break (ad-flow widget
  test).

## 5. Owner actions before real purchases

1. Approve the product line-up and prices. Create the products in Play
   Console and App Store Connect, with the same ids as
   `PurchaseCatalog.standard`.
2. Approve adding the `in_app_purchase` plugin. On Android it adds the
   `com.android.vending.BILLING` permission. It would be wrapped as a
   third `PurchaseService`.
3. Approve and provide a verification backend:
   - it validates purchase tokens with the Google Play Developer API and
     transactions with the App Store Server API;
   - its credentials live on the server, never in the app.
   A `PurchaseVerifier` would call it. Until then, `NoPurchaseVerifier`
   delivers nothing.
4. Review store policies, refunds and the privacy and data-safety forms
   (Phase 15).
