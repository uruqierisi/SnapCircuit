/// A product as the store presents it: its localized title and price
/// text come from the store, never from the game (Phase 12, D-066).
final class StoreProduct {
  const StoreProduct({
    required this.id,
    required this.title,
    required this.price,
  });

  final String id;
  final String title;

  /// Localized price exactly as the store formats it.
  final String price;
}

/// Where a receipt came from. [sandbox] receipts are produced only by
/// the debug-only test store.
enum ReceiptSource { store, sandbox }

/// Proof of a paid transaction, to be verified before anything is
/// delivered.
final class PurchaseReceipt {
  const PurchaseReceipt({
    required this.productId,
    required this.transactionId,
    required this.source,
    this.verificationData = '',
  });

  final String productId;
  final String transactionId;
  final ReceiptSource source;

  /// Opaque store data for server-side verification.
  final String verificationData;
}

/// Why a purchase did not complete.
enum PurchaseFailure { unavailable, notAllowed, error }

/// How one purchase attempt ended.
sealed class PurchaseResult {
  const PurchaseResult();
}

/// Paid: deliver after verification, then [PurchaseService.finish].
final class PurchasePaid extends PurchaseResult {
  const PurchasePaid(this.receipt);
  final PurchaseReceipt receipt;
}

/// Awaiting payment (for example a parent's approval or a cash payment).
/// It arrives later through [PurchaseService.unfinished].
final class PurchasePending extends PurchaseResult {
  const PurchasePending();
}

final class PurchaseCancelled extends PurchaseResult {
  const PurchaseCancelled();
}

final class PurchaseFailed extends PurchaseResult {
  const PurchaseFailed(this.failure);
  final PurchaseFailure failure;
}

/// The store (Phase 12, D-066). Features depend on this interface only;
/// the composition root installs the implementation. Release builds get
/// [NoPurchaseService] until the owner configures real store products.
abstract interface class PurchaseService {
  /// True only for a store that can really sell.
  bool get isLive;

  String get name;

  /// Store details for [ids]; products the store does not know are left
  /// out.
  Future<List<StoreProduct>> products(Set<String> ids);

  Future<PurchaseResult> buy(String productId);

  /// Paid transactions not yet finished: pending ones that completed, or
  /// a delivery interrupted by a crash. Delivered on every launch.
  Future<List<PurchaseReceipt>> unfinished();

  /// Owned non-consumables, for Restore Purchases.
  Future<List<PurchaseReceipt>> restore();

  /// Acknowledges [receipt] once its delivery is saved. Stores refund
  /// purchases that are never acknowledged.
  Future<void> finish(PurchaseReceipt receipt);
}

/// No store: the release default. Offers nothing, sells nothing.
final class NoPurchaseService implements PurchaseService {
  const NoPurchaseService();

  @override
  bool get isLive => false;

  @override
  String get name => 'none';

  @override
  Future<List<StoreProduct>> products(Set<String> ids) async => const [];

  @override
  Future<PurchaseResult> buy(String productId) async =>
      const PurchaseFailed(PurchaseFailure.unavailable);

  @override
  Future<List<PurchaseReceipt>> unfinished() async => const [];

  @override
  Future<List<PurchaseReceipt>> restore() async => const [];

  @override
  Future<void> finish(PurchaseReceipt receipt) async {}
}
