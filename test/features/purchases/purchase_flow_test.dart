import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/shell/hub_tab.dart';
import 'package:snap_circuit/features/purchases/purchase_flow.dart';
import 'package:snap_circuit/features/purchases/purchase_providers.dart';
import 'package:snap_circuit/features/store/sig_store_screen.dart';
import 'package:snap_circuit/game/purchases/power_deals.dart';
import 'package:snap_circuit/services/purchases/purchase_service.dart';
import 'package:snap_circuit/services/purchases/purchase_verifier.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_purchase_service.dart';
import '../../services/fake_save_store.dart';

List<Override> _store(
  PurchaseService service, {
  PurchaseVerifier verifier = const AcceptingVerifier(),
}) => [
  purchaseServiceProvider.overrideWithValue(service),
  purchaseVerifierProvider.overrideWithValue(verifier),
];

Future<void> _openStore(WidgetTester tester) async {
  container(tester).read(hubTabProvider.notifier).select(SigHubTab.store);
  await pumpFrames(tester, total: const Duration(seconds: 1));
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pump();
  await tester.tap(find.text(text));
  await pumpFrames(tester, total: const Duration(seconds: 1));
}

/// The store screen's element is a [WidgetRef], as the flows expect.
WidgetRef _ref(WidgetTester tester) =>
    tester.element(find.byType(SigStoreScreen)) as WidgetRef;

Map<String, Object?> _savedLedger(FakeSaveStore saves) =>
    (jsonDecode(saves.primary!) as Map<String, Object?>)['purchases']!
        as Map<String, Object?>;

void main() {
  setUpAll(loadRealFonts);

  testWidgets('without a store the real-money section is hidden', (
    tester,
  ) async {
    await bootToMenu(tester, saves: seededSaves(3));
    await _openStore(tester);
    expect(find.text('ENERGY PACKS'), findsNothing);
    expect(find.text('No real-money purchases in this version.'), findsOne);
  });

  testWidgets('a verified coin pack is delivered once, saved, then '
      'acknowledged; a repeated callback adds nothing', (tester) async {
    final receipt = storeReceipt('coins_small', 'GPA.1');
    final store = ScriptedPurchaseService(results: [PurchasePaid(receipt)]);
    final saves = seededSaves(3);
    await bootToMenu(tester, saves: saves, extra: _store(store));
    await _openStore(tester);
    expect(find.text('ENERGY PACKS'), findsOneWidget);
    expect(find.text('€0.99'), findsOneWidget, reason: 'store price text');
    final before = player(tester).wallet.balance;

    await _tap(tester, '€0.99');
    expect(player(tester).wallet.balance, before + 500);
    expect(store.finished, ['GPA.1']);
    expect(_savedLedger(saves)['transactions'], ['GPA.1']);
    expect(find.text('Purchase complete. Thank you!'), findsOneWidget);

    // The store reports the same transaction again.
    store.open.add(receipt);
    final outcome = await deliverReceipt(_ref(tester), receipt);
    expect(outcome, PurchaseFlowResult.alreadyDelivered);
    expect(player(tester).wallet.balance, before + 500);
  });

  testWidgets('the Power Deal shows with a store, labelled as test store, '
      'and delivers its coins; packs never list it twice', (tester) async {
    final receipt = storeReceipt('deal_spark_bundle', 'GPA.D');
    final store = ScriptedPurchaseService(results: [PurchasePaid(receipt)]);
    await bootToMenu(
      tester,
      saves: seededSaves(3),
      extra: [
        ..._store(store),
        acceptSandboxProvider.overrideWithValue(true),
        powerDealsProvider.overrideWithValue(
          const PowerDealSchedule(
            windowDays: 3,
            deals: [
              PowerDeal(productId: 'deal_spark_bundle', title: 'Spark Bundle'),
            ],
          ),
        ),
      ],
    );
    await _openStore(tester);
    expect(find.text('POWER DEAL'), findsOneWidget);
    expect(find.text('TEST STORE'), findsOneWidget);
    expect(find.textContaining('ENDS IN'), findsOneWidget);
    expect(find.text('€9.99'), findsNothing, reason: 'other deal not listed');
    final before = player(tester).wallet.balance;
    await _tap(tester, '€4.99');
    expect(player(tester).wallet.balance, before + 2000);
    expect(find.text('€4.99'), findsOneWidget, reason: 'listed once');
  });

  testWidgets('a pending payment delivers nothing until it clears, then '
      'arrives when the store opens', (tester) async {
    final store = ScriptedPurchaseService(results: [const PurchasePending()]);
    await bootToMenu(tester, saves: seededSaves(3), extra: _store(store));
    await _openStore(tester);
    final before = player(tester).wallet.balance;
    await _tap(tester, '€1.99');
    expect(find.textContaining('Payment pending'), findsOneWidget);
    expect(player(tester).wallet.balance, before);

    store.open.add(storeReceipt('coins_medium', 'GPA.7'));
    expect(await deliverUnfinished(_ref(tester)), 1);
    expect(player(tester).wallet.balance, before + 1200);
    expect(store.finished, ['GPA.7']);
    expect(await deliverUnfinished(_ref(tester)), 0);
  });

  testWidgets('an unverifiable payment is kept unfinished and pays nothing', (
    tester,
  ) async {
    final store = ScriptedPurchaseService(
      results: [PurchasePaid(storeReceipt('coins_large', 'GPA.3'))],
    );
    await bootToMenu(
      tester,
      saves: seededSaves(3),
      extra: _store(store, verifier: const NoPurchaseVerifier()),
    );
    await _openStore(tester);
    final before = player(tester).wallet.balance;
    await _tap(tester, '€3.99');
    expect(find.textContaining('once it is verified'), findsOneWidget);
    expect(player(tester).wallet.balance, before);
    expect(store.finished, isEmpty, reason: 'never acknowledged unverified');
    expect(store.open, hasLength(1));
    expect(player(tester).purchases.transactions, isEmpty);
  });

  testWidgets('cancelled and failed purchases change nothing', (tester) async {
    final store = ScriptedPurchaseService(
      results: [
        const PurchaseCancelled(),
        const PurchaseFailed(PurchaseFailure.error),
      ],
    );
    await bootToMenu(tester, saves: seededSaves(3), extra: _store(store));
    await _openStore(tester);
    final before = player(tester);
    await _tap(tester, '€0.99');
    expect(find.textContaining('Nothing was charged'), findsOneWidget);
    await _tap(tester, '€0.99');
    expect(find.textContaining('could not be completed'), findsOneWidget);
    expect(player(tester).wallet, before.wallet);
    expect(player(tester).purchases, before.purchases);
  });

  testWidgets('Remove Ads is bought once and shown as OWNED', (tester) async {
    final receipt = storeReceipt('remove_ads', 'GPA.9');
    final store = ScriptedPurchaseService(results: [PurchasePaid(receipt)]);
    await bootToMenu(tester, saves: seededSaves(3), extra: _store(store));
    await _openStore(tester);
    await _tap(tester, '€2.99');
    expect(player(tester).purchases.owns('remove_ads'), isTrue);
    expect(find.text('OWNED'), findsOneWidget);
    expect(find.text('Owned · no automatic ads'), findsOneWidget);
  });

  testWidgets('a new install restores Remove Ads from the store, once', (
    tester,
  ) async {
    final reinstall = ScriptedPurchaseService()
      ..owned.add(storeReceipt('remove_ads', 'GPA.9'));
    await bootToMenu(tester, saves: seededSaves(3), extra: _store(reinstall));
    await _openStore(tester);
    expect(player(tester).purchases.owns('remove_ads'), isFalse);
    await _tap(tester, 'RESTORE PURCHASES');
    expect(player(tester).purchases.owns('remove_ads'), isTrue);
    expect(find.text('Purchases restored.'), findsOneWidget);
    await _tap(tester, 'RESTORE PURCHASES');
    expect(find.text('Nothing to restore.'), findsOneWidget);
  });
}
