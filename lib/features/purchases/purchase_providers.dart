import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/game/purchases/power_deals.dart';
import 'package:snap_circuit/game/purchases/purchase_catalog.dart';
import 'package:snap_circuit/services/purchases/dev_purchase_service.dart';
import 'package:snap_circuit/services/purchases/purchase_service.dart';
import 'package:snap_circuit/services/purchases/purchase_verifier.dart';

/// Opt-in for the test store: `--dart-define=SNAP_DEV_IAP=true`.
const bool devPurchasesRequested = bool.fromEnvironment('SNAP_DEV_IAP');

/// The store wiring the composition root installs (Phase 12, D-066).
typedef PurchaseWiring = ({
  PurchaseService service,
  PurchaseVerifier verifier,
  bool acceptSandbox,
});

/// A release build always gets no store and no verifier, so nothing can
/// be sold or delivered until the owner configures real products and
/// server verification. The test store exists only in debug builds that
/// ask for it.
PurchaseWiring purchasesFor({
  required bool release,
  required bool devStore,
  required DevPurchasePresenter present,
  required PurchaseCatalog catalog,
  required int Function() now,
}) => release || !devStore
    ? (
        service: const NoPurchaseService(),
        verifier: const NoPurchaseVerifier(),
        acceptSandbox: false,
      )
    : (
        service: DevPurchaseService(
          present,
          nonConsumables: {
            for (final p in catalog.products)
              if (p.kind == ProductKind.nonConsumable) p.id,
          },
          now: now,
        ),
        verifier: const SandboxPurchaseVerifier(),
        acceptSandbox: true,
      );

final purchaseCatalogProvider = Provider<PurchaseCatalog>(
  (_) => PurchaseCatalog.standard,
);

/// Power Deal windows (Phase 17, D-072).
final powerDealsProvider = Provider<PowerDealSchedule>(
  (_) => PowerDealSchedule.v1,
);

final purchaseServiceProvider = Provider<PurchaseService>(
  (_) => const NoPurchaseService(),
);

final purchaseVerifierProvider = Provider<PurchaseVerifier>(
  (_) => const NoPurchaseVerifier(),
);

/// True only with the debug test store (sandbox receipts).
final acceptSandboxProvider = Provider<bool>((_) => false);

/// The offered products as the store presents them; empty without a
/// live store, which hides the real-money section entirely.
final storeProductsProvider = FutureProvider<List<StoreProduct>>((ref) async {
  final service = ref.watch(purchaseServiceProvider);
  if (!service.isLive) return const [];
  return service.products(ref.watch(purchaseCatalogProvider).ids);
});
