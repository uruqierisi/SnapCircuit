import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/purchases/purchase_catalog.dart';
import 'package:snap_circuit/game/purchases/verified_purchase.dart';

/// Real-money delivery rules (Phase 12, D-066). Each one is a single
/// state change saved atomically: the goods and the ledger entry move
/// together, so a transaction is delivered exactly once.
extension PlayerPurchases on PlayerState {
  /// Whether an owned product switches interstitials off.
  bool adsRemoved(PurchaseCatalog catalog) =>
      catalog.products.any((p) => p.removesAds && purchases.owns(p.id));

  /// Delivers a verified purchase. [acceptSandbox] is true only in debug
  /// builds running the test store.
  PlayerOutcome deliverPurchase(
    VerifiedPurchase purchase,
    PurchaseCatalog catalog, {
    required bool acceptSandbox,
    required int nowMs,
  }) {
    if (purchase.verification == PurchaseVerification.sandbox &&
        !acceptSandbox) {
      return const PlayerRejected(PlayerRejection.purchaseUnverified);
    }
    if (purchases.delivered(purchase.transactionId)) {
      return const PlayerRejected(PlayerRejection.purchaseDelivered);
    }
    final product = catalog.byId(purchase.productId);
    if (product == null) {
      return const PlayerRejected(PlayerRejection.purchaseUnknown);
    }
    switch (product.kind) {
      case ProductKind.nonConsumable:
        return PlayerUpdated(
          copyWith(
            purchases: purchases.record(
              purchase.transactionId,
              entitlement: product.id,
            ),
          ),
        );
      case ProductKind.consumable:
        final paid = wallet.apply(
          CoinTransaction(
            id: 'iap:${purchase.transactionId}',
            amount: product.coins,
            reason: CoinReason.realMoneyPurchase,
            atMs: nowMs,
          ),
        );
        if (paid is! WalletApplied) {
          return const PlayerRejected(PlayerRejection.purchaseDelivered);
        }
        return PlayerUpdated(
          copyWith(
            wallet: paid.wallet,
            purchases: purchases.record(purchase.transactionId),
          ),
        );
    }
  }

  /// Restores owned non-consumables from verified store records.
  /// Consumables are never restored: their coins were delivered already.
  PlayerOutcome restorePurchases(
    Iterable<VerifiedPurchase> restored,
    PurchaseCatalog catalog, {
    required bool acceptSandbox,
  }) {
    var ledger = purchases;
    for (final r in restored) {
      final product = catalog.byId(r.productId);
      if (product == null ||
          product.kind != ProductKind.nonConsumable ||
          ledger.owns(product.id) ||
          (r.verification == PurchaseVerification.sandbox && !acceptSandbox)) {
        continue;
      }
      ledger = ledger.record(r.transactionId, entitlement: product.id);
    }
    if (identical(ledger, purchases)) {
      return const PlayerRejected(PlayerRejection.nothingToRestore);
    }
    return PlayerUpdated(copyWith(purchases: ledger));
  }
}
