import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/features/analytics/analytics_providers.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/purchases/purchase_providers.dart';
import 'package:snap_circuit/game/progression/player_purchases.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/purchases/verified_purchase.dart';
import 'package:snap_circuit/services/purchases/purchase_service.dart';
import 'package:snap_circuit/services/purchases/purchase_verifier.dart';

/// How a purchase flow ended, from the player's side.
enum PurchaseFlowResult {
  delivered,
  alreadyDelivered,
  pending,
  cancelled,
  failed,

  /// Paid, but not verifiable now: kept unfinished and retried later.
  unverified,
  restored,
  nothingToRestore,
}

String purchaseFlowMessage(PurchaseFlowResult result) => switch (result) {
  PurchaseFlowResult.delivered => 'Purchase complete. Thank you!',
  PurchaseFlowResult.alreadyDelivered => 'This purchase was already added.',
  PurchaseFlowResult.pending =>
    'Payment pending. It will be added once it clears.',
  PurchaseFlowResult.cancelled => 'Purchase cancelled. Nothing was charged.',
  PurchaseFlowResult.failed => 'The purchase could not be completed.',
  PurchaseFlowResult.unverified =>
    'Payment received. It will be added once it is verified.',
  PurchaseFlowResult.restored => 'Purchases restored.',
  PurchaseFlowResult.nothingToRestore => 'Nothing to restore.',
};

/// Buys [productId] through the store, then delivers it (Phase 12).
Future<PurchaseFlowResult> buyProduct(WidgetRef ref, String productId) async {
  final result = await ref.read(purchaseServiceProvider).buy(productId);
  final flow = switch (result) {
    PurchasePaid(:final receipt) => await deliverReceipt(ref, receipt),
    PurchasePending() => PurchaseFlowResult.pending,
    PurchaseCancelled() => PurchaseFlowResult.cancelled,
    PurchaseFailed() => PurchaseFlowResult.failed,
  };
  // Purchase state transitions (Phase 13): product and outcome only.
  track(ref, 'purchase_state', {'product': productId, 'state': flow.name});
  return flow;
}

/// Verifies [receipt], saves its delivery, and only then acknowledges it
/// to the store, so a crash at any point delivers it exactly once on the
/// next launch. Rejected or unverifiable receipts are never acknowledged.
Future<PurchaseFlowResult> deliverReceipt(
  WidgetRef ref,
  PurchaseReceipt receipt,
) async {
  final service = ref.read(purchaseServiceProvider);
  final verdict = await ref.read(purchaseVerifierProvider).verify(receipt);
  final VerifiedPurchase purchase;
  switch (verdict) {
    case Verified(purchase: final p):
      purchase = p;
    case VerificationRejected():
      return PurchaseFlowResult.failed;
    case VerificationUnavailable():
      return PurchaseFlowResult.unverified;
  }
  final catalog = ref.read(purchaseCatalogProvider);
  final sandbox = ref.read(acceptSandboxProvider);
  final outcome = await ref
      .read(playerControllerProvider.notifier)
      .command(
        (player, _, _, now) => player.deliverPurchase(
          purchase,
          catalog,
          acceptSandbox: sandbox,
          nowMs: now,
        ),
      );
  switch (outcome) {
    case PlayerUpdated():
      await service.finish(receipt);
      return PurchaseFlowResult.delivered;
    case PlayerRejected(reason: PlayerRejection.purchaseDelivered):
      // Delivered before (a repeated callback): safe to acknowledge.
      await service.finish(receipt);
      return PurchaseFlowResult.alreadyDelivered;
    case PlayerRejected():
      return PurchaseFlowResult.failed;
  }
}

/// Delivers every paid but unfinished transaction (launch, store open).
/// Returns how many were newly delivered.
Future<int> deliverUnfinished(WidgetRef ref) async {
  final service = ref.read(purchaseServiceProvider);
  if (!service.isLive) return 0;
  var delivered = 0;
  for (final receipt in await service.unfinished()) {
    if (await deliverReceipt(ref, receipt) == PurchaseFlowResult.delivered) {
      delivered++;
    }
  }
  return delivered;
}

/// Restores owned non-consumables (Remove Ads) from verified records.
Future<PurchaseFlowResult> restoreOwned(WidgetRef ref) async {
  final service = ref.read(purchaseServiceProvider);
  final verifier = ref.read(purchaseVerifierProvider);
  final verified = <VerifiedPurchase>[];
  for (final receipt in await service.restore()) {
    if (await verifier.verify(receipt) case Verified(:final purchase)) {
      verified.add(purchase);
    }
  }
  final catalog = ref.read(purchaseCatalogProvider);
  final sandbox = ref.read(acceptSandboxProvider);
  final outcome = await ref
      .read(playerControllerProvider.notifier)
      .command(
        (player, _, _, _) =>
            player.restorePurchases(verified, catalog, acceptSandbox: sandbox),
      );
  return outcome is PlayerUpdated
      ? PurchaseFlowResult.restored
      : PurchaseFlowResult.nothingToRestore;
}
