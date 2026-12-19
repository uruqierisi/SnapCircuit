import 'package:snap_circuit/services/purchases/purchase_service.dart';

/// What the developer chose in the test-store sheet.
enum DevPurchaseChoice { pay, pending, cancel, fail }

/// Shows the test-store sheet for [product] and reports the choice.
typedef DevPurchasePresenter = Future<DevPurchaseChoice> Function(
  StoreProduct product,
);

/// A development stand-in for the store, for debug builds started with
/// `SNAP_DEV_IAP=true` only. No money moves: every receipt is a sandbox
/// receipt, which release builds never accept. Prices are labelled TEST.
final class DevPurchaseService implements PurchaseService {
  DevPurchaseService(
    this._present, {
    required this.nonConsumables,
    required this.now,
  });

  final DevPurchasePresenter _present;

  /// Product ids that are owned for good (restorable).
  final Set<String> nonConsumables;

  /// Wall clock for unique transaction ids across launches.
  final int Function() now;
  int _serial = 0;

  /// Paid but not finished, including pending ones that "cleared".
  final List<PurchaseReceipt> _open = [];
  final List<PurchaseReceipt> _owned = [];

  static const Map<String, String> _testPrices = {
    'coins_small': 'TEST 0.99',
    'coins_medium': 'TEST 1.99',
    'coins_large': 'TEST 3.99',
    'remove_ads': 'TEST 2.99',
    'deal_spark_bundle': 'TEST 4.99',
    'deal_surge_bundle': 'TEST 9.99',
  };

  /// The labelled test price of [id] (host renders use the same text the
  /// emulator's test store shows).
  static String testPrice(String id) => _testPrices[id] ?? 'TEST';

  @override
  bool get isLive => true;

  @override
  String get name => 'dev-store';

  @override
  Future<List<StoreProduct>> products(Set<String> ids) async => [
    for (final id in ids)
      StoreProduct(
        id: id,
        title: id.replaceAll('_', ' ').toUpperCase(),
        price: testPrice(id),
      ),
  ];

  @override
  Future<PurchaseResult> buy(String productId) async {
    final listed = await products({productId});
    final choice = await _present(listed.single);
    switch (choice) {
      case DevPurchaseChoice.cancel:
        return const PurchaseCancelled();
      case DevPurchaseChoice.fail:
        return const PurchaseFailed(PurchaseFailure.error);
      case DevPurchaseChoice.pending:
        // Clears on the next unfinished() call, as a pending payment would.
        _open.add(_receipt(productId));
        return const PurchasePending();
      case DevPurchaseChoice.pay:
        final receipt = _receipt(productId);
        _open.add(receipt);
        return PurchasePaid(receipt);
    }
  }

  PurchaseReceipt _receipt(String productId) => PurchaseReceipt(
    productId: productId,
    transactionId: 'dev-${now()}-${_serial++}',
    source: ReceiptSource.sandbox,
  );

  @override
  Future<List<PurchaseReceipt>> unfinished() async => List.of(_open);

  @override
  Future<List<PurchaseReceipt>> restore() async => List.of(_owned);

  @override
  Future<void> finish(PurchaseReceipt receipt) async {
    _open.removeWhere((r) => r.transactionId == receipt.transactionId);
    if (nonConsumables.contains(receipt.productId) &&
        !_owned.any((r) => r.productId == receipt.productId)) {
      _owned.add(receipt);
    }
  }
}
