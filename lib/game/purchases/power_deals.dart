/// One limited-time featured bundle (Phase 17, D-072). It names a catalog
/// product; the price is whatever the store reports, so there is never a
/// "was" price or an invented discount.
final class PowerDeal {
  const PowerDeal({required this.productId, required this.title});

  final String productId;
  final String title;
}

/// A deal that is on now, and the local day it ends (exclusive).
typedef ActiveDeal = ({PowerDeal deal, int endDay});

/// Power Deals rotate on fixed windows of local days, the same for every
/// player and fully determined by the day number: no countdown resets, no
/// per-player pressure. Real-money only, so they appear only where a
/// store exists (the debug test store until production IAP is approved).
final class PowerDealSchedule {
  const PowerDealSchedule({required this.windowDays, required this.deals})
    : assert(windowDays > 0, 'windows must last at least a day');

  final int windowDays;
  final List<PowerDeal> deals;

  /// Provisional v1: two bundles, three days each, alternating.
  static const PowerDealSchedule v1 = PowerDealSchedule(
    windowDays: 3,
    deals: [
      PowerDeal(productId: 'deal_spark_bundle', title: 'Spark Bundle'),
      PowerDeal(productId: 'deal_surge_bundle', title: 'Surge Bundle'),
    ],
  );

  Set<String> get productIds => {for (final d in deals) d.productId};

  /// The deal running on local day [today], or null without deals.
  ActiveDeal? activeOn(int today) {
    if (deals.isEmpty) return null;
    final window = today ~/ windowDays;
    final deal = deals[window % deals.length];
    return (deal: deal, endDay: (window + 1) * windowDays);
  }
}
