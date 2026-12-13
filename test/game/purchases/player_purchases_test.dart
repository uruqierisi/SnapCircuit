import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/progression/player_purchases.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/purchases/purchase_catalog.dart';
import 'package:snap_circuit/game/purchases/purchase_ledger.dart';
import 'package:snap_circuit/game/purchases/verified_purchase.dart';

void main() {
  const catalog = PurchaseCatalog.standard;
  const now = 5000;

  PlayerState player({int coins = 100, PurchaseLedger? ledger}) => PlayerState(
    progress: ProgressState.initial(),
    wallet: Wallet(balance: coins),
    lives: const LivesState.full(5),
    purchases: ledger,
  );

  VerifiedPurchase bought(
    String product,
    String tx, {
    PurchaseVerification by = PurchaseVerification.store,
  }) =>
      VerifiedPurchase(productId: product, transactionId: tx, verification: by);

  PlayerState ok(PlayerOutcome o) => switch (o) {
    PlayerUpdated(:final state) => state,
    PlayerRejected(:final reason) => throw StateError('rejected: $reason'),
  };

  PlayerRejection refused(PlayerOutcome o) => switch (o) {
    PlayerRejected(:final reason) => reason,
    PlayerUpdated() => throw StateError('unexpectedly applied'),
  };

  test('a verified coin pack credits its coins once', () {
    final first = ok(
      player().deliverPurchase(
        bought('coins_small', 'GPA.1'),
        catalog,
        acceptSandbox: false,
        nowMs: now,
      ),
    );
    expect(first.wallet.balance, 600);
    expect(first.purchases.delivered('GPA.1'), isTrue);
    expect(
      refused(
        first.deliverPurchase(
          bought('coins_small', 'GPA.1'),
          catalog,
          acceptSandbox: false,
          nowMs: now,
        ),
      ),
      PlayerRejection.purchaseDelivered,
    );
  });

  test('a second transaction of the same pack credits again', () {
    var p = player();
    for (final tx in ['a', 'b']) {
      p = ok(
        p.deliverPurchase(
          bought('coins_medium', tx),
          catalog,
          acceptSandbox: false,
          nowMs: now,
        ),
      );
    }
    expect(p.wallet.balance, 100 + 2400);
  });

  test('Remove Ads becomes an entitlement and switches interstitials off', () {
    expect(player().adsRemoved(catalog), isFalse);
    final p = ok(
      player().deliverPurchase(
        bought('remove_ads', 'GPA.9'),
        catalog,
        acceptSandbox: false,
        nowMs: now,
      ),
    );
    expect(p.purchases.owns('remove_ads'), isTrue);
    expect(p.adsRemoved(catalog), isTrue);
    expect(p.wallet.balance, 100);
  });

  test('sandbox purchases are refused unless explicitly accepted', () {
    final sandbox = bought(
      'coins_small',
      'dev-1',
      by: PurchaseVerification.sandbox,
    );
    expect(
      refused(
        player().deliverPurchase(
          sandbox,
          catalog,
          acceptSandbox: false,
          nowMs: now,
        ),
      ),
      PlayerRejection.purchaseUnverified,
    );
    expect(
      ok(
        player().deliverPurchase(
          sandbox,
          catalog,
          acceptSandbox: true,
          nowMs: now,
        ),
      ).wallet.balance,
      600,
    );
  });

  test('unknown products are refused and change nothing', () {
    expect(
      refused(
        player().deliverPurchase(
          bought('mystery', 'x'),
          catalog,
          acceptSandbox: false,
          nowMs: now,
        ),
      ),
      PlayerRejection.purchaseUnknown,
    );
  });

  test('restore brings back non-consumables only, once', () {
    final records = [
      bought('remove_ads', 'GPA.9'),
      bought('coins_large', 'GPA.10'),
    ];
    final restored = ok(
      player().restorePurchases(records, catalog, acceptSandbox: false),
    );
    expect(restored.purchases.owns('remove_ads'), isTrue);
    expect(restored.wallet.balance, 100);
    expect(restored.purchases.delivered('GPA.10'), isFalse);
    expect(
      refused(
        restored.restorePurchases(records, catalog, acceptSandbox: false),
      ),
      PlayerRejection.nothingToRestore,
    );
  });

  test('the ledger round-trips through JSON', () {
    final ledger = PurchaseLedger(
      transactions: const ['b', 'a'],
      entitlements: const ['remove_ads'],
    );
    expect(PurchaseLedger.fromJson(ledger.toJson()), ledger);
    expect(ledger.toJson()['transactions'], ['a', 'b']);
  });
}
