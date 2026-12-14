/// Whether a product is used up when delivered (coins) or owned for good
/// (an entitlement such as Remove Ads). Stores treat the two differently:
/// only non-consumables are restored.
enum ProductKind { consumable, nonConsumable }

/// One real-money product the game knows how to deliver (Phase 12,
/// D-066). It carries what the player receives, never a price: prices
/// are localized by the store and shown as the store reports them.
final class PurchaseProduct {
  const PurchaseProduct({
    required this.id,
    required this.kind,
    this.coins = 0,
    this.removesAds = false,
    this.isPowerDeal = false,
  }) : assert(coins >= 0, 'coins must not be negative');

  /// The store product identifier.
  final String id;
  final ProductKind kind;

  /// Coins credited on delivery (consumables).
  final int coins;

  /// Owning this product switches interstitial ads off.
  final bool removesAds;

  /// Offered only as a Power Deal while its window is on (Phase 17),
  /// never in the regular pack list.
  final bool isPowerDeal;
}

/// The products offered, kept in versioned config like the economy.
/// Contents are provisional defaults; prices and the final line-up need
/// the owner's approval before any store product is created (GDD §48).
final class PurchaseCatalog {
  const PurchaseCatalog(this.products);

  final List<PurchaseProduct> products;

  static const PurchaseCatalog standard = PurchaseCatalog([
    PurchaseProduct(
      id: 'coins_small',
      kind: ProductKind.consumable,
      coins: 500,
    ),
    PurchaseProduct(
      id: 'coins_medium',
      kind: ProductKind.consumable,
      coins: 1200,
    ),
    PurchaseProduct(
      id: 'coins_large',
      kind: ProductKind.consumable,
      coins: 3000,
    ),
    // Power Deal bundles (Phase 17, D-072): offered only while their
    // window is on (PowerDealSchedule); provisional contents.
    PurchaseProduct(
      id: 'deal_spark_bundle',
      kind: ProductKind.consumable,
      coins: 2000,
      isPowerDeal: true,
    ),
    PurchaseProduct(
      id: 'deal_surge_bundle',
      kind: ProductKind.consumable,
      coins: 5000,
      isPowerDeal: true,
    ),
    PurchaseProduct(
      id: 'remove_ads',
      kind: ProductKind.nonConsumable,
      removesAds: true,
    ),
  ]);

  Set<String> get ids => {for (final p in products) p.id};

  PurchaseProduct? byId(String id) {
    for (final p in products) {
      if (p.id == id) return p;
    }
    return null;
  }
}
