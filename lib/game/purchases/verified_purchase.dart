/// Who vouched for a purchase. Only [store] and [server] verification
/// can back production monetization; [sandbox] comes from the debug-only
/// test store and is refused unless sandbox purchases are accepted.
enum PurchaseVerification { store, server, sandbox }

/// A purchase whose transaction a verifier accepted (Phase 12, D-066).
/// The game grants goods only for one of these, never for a client-side
/// "purchased" flag.
final class VerifiedPurchase {
  const VerifiedPurchase({
    required this.productId,
    required this.transactionId,
    required this.verification,
  });

  final String productId;

  /// The store's transaction (order) id; each one is delivered once.
  final String transactionId;
  final PurchaseVerification verification;
}
