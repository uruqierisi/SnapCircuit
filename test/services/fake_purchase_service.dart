import 'package:snap_circuit/game/purchases/verified_purchase.dart';
import 'package:snap_circuit/services/purchases/purchase_service.dart';
import 'package:snap_circuit/services/purchases/purchase_verifier.dart';

/// A live store whose purchase outcomes the test scripts.
final class ScriptedPurchaseService implements PurchaseService {
  ScriptedPurchaseService({List<PurchaseResult> results = const []})
    : _results = List.of(results);

  final List<PurchaseResult> _results;
  final List<PurchaseReceipt> open = [];
  final List<PurchaseReceipt> owned = [];
  final List<String> finished = [];

  static const Map<String, String> prices = {
    'coins_small': '€0.99',
    'coins_medium': '€1.99',
    'coins_large': '€3.99',
    'remove_ads': '€2.99',
    'deal_spark_bundle': '€4.99',
    'deal_surge_bundle': '€9.99',
  };

  @override
  bool get isLive => true;

  @override
  String get name => 'scripted';

  @override
  Future<List<StoreProduct>> products(Set<String> ids) async => [
    for (final id in ids)
      if (prices[id] case final price?)
        StoreProduct(id: id, title: id, price: price),
  ];

  @override
  Future<PurchaseResult> buy(String productId) async {
    final result = _results.removeAt(0);
    if (result case PurchasePaid(:final receipt)) open.add(receipt);
    return result;
  }

  @override
  Future<List<PurchaseReceipt>> unfinished() async => List.of(open);

  @override
  Future<List<PurchaseReceipt>> restore() async => List.of(owned);

  @override
  Future<void> finish(PurchaseReceipt receipt) async {
    finished.add(receipt.transactionId);
    open.removeWhere((r) => r.transactionId == receipt.transactionId);
  }
}

/// Stands in for server verification: accepts every receipt as a store
/// purchase.
final class AcceptingVerifier implements PurchaseVerifier {
  const AcceptingVerifier();

  @override
  Future<Verification> verify(PurchaseReceipt receipt) async => Verified(
    VerifiedPurchase(
      productId: receipt.productId,
      transactionId: receipt.transactionId,
      verification: PurchaseVerification.store,
    ),
  );
}

PurchaseReceipt storeReceipt(String product, String tx) => PurchaseReceipt(
  productId: product,
  transactionId: tx,
  source: ReceiptSource.store,
);
