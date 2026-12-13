import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/purchases/purchase_providers.dart';
import 'package:snap_circuit/game/purchases/purchase_catalog.dart';
import 'package:snap_circuit/services/purchases/dev_purchase_service.dart';
import 'package:snap_circuit/services/purchases/purchase_service.dart';
import 'package:snap_circuit/services/purchases/purchase_verifier.dart';

void main() {
  DevPurchaseService store(List<DevPurchaseChoice> choices) {
    final queue = List.of(choices);
    return DevPurchaseService(
      (_) async => queue.removeAt(0),
      nonConsumables: const {'remove_ads'},
      now: () => 42,
    );
  }

  test('a release build never gets the test store or a verifier, even '
      'when asked', () {
    final wiring = purchasesFor(
      release: true,
      devStore: true,
      present: (_) async => DevPurchaseChoice.pay,
      catalog: PurchaseCatalog.standard,
      now: () => 0,
    );
    expect(wiring.service, isA<NoPurchaseService>());
    expect(wiring.verifier, isA<NoPurchaseVerifier>());
    expect(wiring.acceptSandbox, isFalse);
  });

  test('a debug build gets the test store only when asked', () {
    PurchaseWiring wire({required bool devStore}) => purchasesFor(
      release: false,
      devStore: devStore,
      present: (_) async => DevPurchaseChoice.pay,
      catalog: PurchaseCatalog.standard,
      now: () => 0,
    );
    expect(wire(devStore: false).service, isA<NoPurchaseService>());
    final dev = wire(devStore: true);
    expect(dev.service, isA<DevPurchaseService>());
    expect(dev.verifier, isA<SandboxPurchaseVerifier>());
    expect(dev.acceptSandbox, isTrue);
  });

  test('the store offers and sells nothing', () async {
    const none = NoPurchaseService();
    expect(none.isLive, isFalse);
    expect(await none.products({'coins_small'}), isEmpty);
    expect(await none.buy('coins_small'), isA<PurchaseFailed>());
    expect(await none.unfinished(), isEmpty);
  });

  test('the test store reports every lifecycle outcome with sandbox '
      'receipts and unique transaction ids', () async {
    final s = store([
      DevPurchaseChoice.pay,
      DevPurchaseChoice.pending,
      DevPurchaseChoice.cancel,
      DevPurchaseChoice.fail,
    ]);
    final paid = await s.buy('coins_small');
    expect(paid, isA<PurchasePaid>());
    expect(await s.buy('coins_small'), isA<PurchasePending>());
    expect(await s.buy('coins_small'), isA<PurchaseCancelled>());
    expect(await s.buy('coins_small'), isA<PurchaseFailed>());
    final open = await s.unfinished();
    expect(open, hasLength(2));
    expect(open.map((r) => r.transactionId).toSet(), hasLength(2));
    expect(open.every((r) => r.source == ReceiptSource.sandbox), isTrue);
    await s.finish(open.first);
    expect(await s.unfinished(), hasLength(1));
  });

  test('only finished non-consumables are restorable', () async {
    final s = store([DevPurchaseChoice.pay, DevPurchaseChoice.pay]);
    final ads = (await s.buy('remove_ads')) as PurchasePaid;
    final coins = (await s.buy('coins_small')) as PurchasePaid;
    expect(await s.restore(), isEmpty);
    await s.finish(ads.receipt);
    await s.finish(coins.receipt);
    final restored = await s.restore();
    expect(restored.map((r) => r.productId), ['remove_ads']);
  });

  test('the sandbox verifier accepts sandbox receipts only', () async {
    const v = SandboxPurchaseVerifier();
    expect(
      await v.verify(
        const PurchaseReceipt(
          productId: 'coins_small',
          transactionId: 'dev-1',
          source: ReceiptSource.sandbox,
        ),
      ),
      isA<Verified>(),
    );
    expect(
      await v.verify(
        const PurchaseReceipt(
          productId: 'coins_small',
          transactionId: 'GPA.1',
          source: ReceiptSource.store,
        ),
      ),
      isA<VerificationRejected>(),
    );
    expect(
      await const NoPurchaseVerifier().verify(
        const PurchaseReceipt(
          productId: 'coins_small',
          transactionId: 'GPA.1',
          source: ReceiptSource.store,
        ),
      ),
      isA<VerificationUnavailable>(),
    );
  });
}
