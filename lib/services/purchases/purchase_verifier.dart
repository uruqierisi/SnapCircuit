import 'package:snap_circuit/game/purchases/verified_purchase.dart';
import 'package:snap_circuit/services/purchases/purchase_service.dart';

/// The verdict on one receipt.
sealed class Verification {
  const Verification();
}

final class Verified extends Verification {
  const Verified(this.purchase);
  final VerifiedPurchase purchase;
}

/// The receipt is not genuine: never deliver, never finish.
final class VerificationRejected extends Verification {
  const VerificationRejected();
}

/// No verdict now (no verifier configured, or it could not be reached):
/// keep the receipt unfinished and try again later.
final class VerificationUnavailable extends Verification {
  const VerificationUnavailable();
}

/// Checks a receipt before goods are delivered (Phase 12, D-066).
/// Production needs server-side verification against Google Play and the
/// App Store, which needs a backend the owner has not approved yet.
abstract interface class PurchaseVerifier {
  Future<Verification> verify(PurchaseReceipt receipt);
}

/// The release default: nothing can be verified, so nothing is
/// delivered. A client-side "purchased" flag is never trusted.
final class NoPurchaseVerifier implements PurchaseVerifier {
  const NoPurchaseVerifier();

  @override
  Future<Verification> verify(PurchaseReceipt receipt) async =>
      const VerificationUnavailable();
}

/// Debug builds with the test store only: accepts sandbox receipts and
/// rejects everything else.
final class SandboxPurchaseVerifier implements PurchaseVerifier {
  const SandboxPurchaseVerifier();

  @override
  Future<Verification> verify(PurchaseReceipt receipt) async =>
      receipt.source == ReceiptSource.sandbox
      ? Verified(
          VerifiedPurchase(
            productId: receipt.productId,
            transactionId: receipt.transactionId,
            verification: PurchaseVerification.sandbox,
          ),
        )
      : const VerificationRejected();
}
