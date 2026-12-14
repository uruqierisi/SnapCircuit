import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/purchases/power_deals.dart';
import 'package:snap_circuit/game/purchases/purchase_catalog.dart';

void main() {
  const s = PowerDealSchedule.v1;

  test('deals rotate on fixed three-day windows, the same for everyone', () {
    final a = s.activeOn(20800)!;
    expect(a.endDay - 20800, inInclusiveRange(1, 3));
    expect(a.endDay % 3, 0);
    // Every day in the window shows the same deal and the same end.
    for (var d = a.endDay - 3; d < a.endDay; d++) {
      expect(s.activeOn(d)!.deal, same(a.deal));
      expect(s.activeOn(d)!.endDay, a.endDay);
    }
    expect(s.activeOn(a.endDay)!.deal, isNot(same(a.deal)));
  });

  test('every deal names a coin product in the catalog', () {
    for (final id in s.productIds) {
      final p = PurchaseCatalog.standard.byId(id);
      expect(p, isNotNull, reason: id);
      expect(p!.kind, ProductKind.consumable);
      expect(p.coins, greaterThan(0));
      expect(p.isPowerDeal, isTrue);
    }
  });

  test('no deal without deals', () {
    expect(
      const PowerDealSchedule(windowDays: 3, deals: []).activeOn(5),
      isNull,
    );
  });
}
