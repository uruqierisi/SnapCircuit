import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/purchases/sig_store_offers.dart';
import 'package:snap_circuit/features/rewards/reward_art.dart';
import 'package:snap_circuit/features/rewards/scene_frame.dart';
import 'package:snap_circuit/features/store/sig_purchase_delivery.dart';
import 'package:snap_circuit/features/store/sig_store.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/player_store.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';
import 'package:snap_circuit/game/purchases/purchase_catalog.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/services/purchases/dev_purchase_service.dart';
import 'package:snap_circuit/services/purchases/purchase_service.dart';
import 'package:snap_circuit/shared/signature/booster_label.dart';

import '../../helpers/real_fonts.dart';
import '../../helpers/render_png.dart';

final GlobalKey _shot = GlobalKey();

/// Phase 18C: Ohmi's Power Workshop and its purchase delivery.
void main() {
  setUpAll(loadRealFonts);
  const config = EconomyConfig.standard;

  SigStoreData data(int coins) => (
    coins: coins,
    lives: 3,
    maxLives: config.maxLives,
    refillCost: config.refillLivesCost,
    offers: [
      for (final (i, pack) in config.storePacks.indexed)
        (
          pack: pack,
          owned: i,
          unlockLevel: 1,
          availability: i == config.storePacks.length - 1
              ? StoreAvailability.locked
              : coins >= pack.price
              ? StoreAvailability.available
              : StoreAvailability.unaffordable,
        ),
    ],
  );

  Future<void> size(WidgetTester tester, double w, double h) async {
    tester.view.physicalSize = Size(w * 3, h * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  List<ImageProvider> art() => [
    SceneBackdrop.image('store_workshop'),
    for (final b in BoosterType.values)
      ResizeImage(
        AssetImage(ArtAssets.reward('booster_${b.code}')),
        width: RewardArt.decode,
      ),
    ResizeImage(
      AssetImage(ArtAssets.reward('lives_refill')),
      width: RewardArt.decode,
    ),
    for (final pose in MascotPose.values) ArtAssets.mascotImage(pose),
  ];

  for (final (w, h) in const [(320.0, 568.0), (360.0, 740.0), (412.0, 915.0)]) {
    for (final p in const [SignaturePalette.light, SignaturePalette.darkMode]) {
      final theme = p.dark ? 'dark' : 'light';
      testWidgets('the workshop lays out at ${w.toInt()} ($theme)', (
        tester,
      ) async {
        await size(tester, w, h);
        StorePack? bought;
        await tester.pumpWidget(
          RepaintBoundary(
            key: _shot,
            child: MaterialApp(
              home: Scaffold(
                body: SigStore(
                  palette: p,
                  data: data(200),
                  onBuy: (pack) => bought = pack,
                  onRefill: () {},
                ),
              ),
            ),
          ),
        );
        await decodeAll(tester, find.byType(SigStore), art());
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(find.text('POWER WORKSHOP'), findsOneWidget);
        expect(find.bySemanticsLabel(RegExp('200 coins')), findsWidgets);
        final first = config.storePacks.first;
        final label =
            'Buy ${first.count} × ${first.booster.label} '
            'for ${first.price} coins';
        await tester.tap(find.bySemanticsLabel(label));
        expect(bought, first);
        await capturePng(
          tester,
          _shot,
          '20_store/workshop_${w.toInt()}_$theme',
        );
      });
    }
  }

  testWidgets('energy packs and the Surge Bundle are test-store labelled', (
    tester,
  ) async {
    await size(tester, 360, 740);
    SigMoneyOffer offer(String id) => (
      product: PurchaseCatalog.standard.byId(id)!,
      store: StoreProduct(
        id: id,
        title: id,
        price: DevPurchaseService.testPrice(id),
      ),
    );
    final bought = <String>[];
    const p = SignaturePalette.darkMode;
    await tester.pumpWidget(
      RepaintBoundary(
        key: _shot,
        child: MaterialApp(
          home: Scaffold(
            backgroundColor: p.backgroundTop,
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: SigStoreOffers(
                palette: p,
                deal: (
                  offer: offer('deal_surge_bundle'),
                  title: 'Surge Bundle',
                  endsIn: const Duration(days: 2, hours: 5),
                ),
                testStore: true,
                offers: [
                  for (final id in [
                    'coins_small',
                    'coins_medium',
                    'coins_large',
                  ])
                    offer(id),
                  offer('remove_ads'),
                ],
                owned: const {'remove_ads'},
                enabled: true,
                onBuy: (product) => bought.add(product.id),
                onRestore: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await decodeAll(tester, find.byType(SigStoreOffers), [
      ResizeImage(AssetImage(ArtAssets.store('surge_bundle')), width: 320),
      for (final c in [500, 1200, 3000])
        ResizeImage(
          AssetImage(SigStoreOffers.coinArt(c)),
          width: RewardArt.decode,
        ),
    ]);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.text('TEST STORE'), findsOneWidget);
    expect(find.text('ENDS IN 2D 05H'), findsOneWidget);
    expect(
      {
        for (final c in [500, 1200, 3000, 5000]) SigStoreOffers.coinArt(c),
      },
      hasLength(4),
      reason: 'each pack size has its own art',
    );
    await tester.tap(find.bySemanticsLabel('Buy 1200 coins for TEST 1.99'));
    expect(bought, ['coins_medium']);
    expect(find.bySemanticsLabel('Remove ads OWNED'), findsOneWidget);
    await capturePng(tester, _shot, '20_store/energy_packs');
  });

  testWidgets('the delivery shows what arrived, then closes by itself', (
    tester,
  ) async {
    await size(tester, 360, 740);
    final lines = RewardDelta(boosters: {BoosterType.undo: 3}).gains;
    final sounds = <SigSound>[];
    var closed = 0;
    await tester.pumpWidget(
      RepaintBoundary(
        key: _shot,
        child: MaterialApp(
          home: Scaffold(
            backgroundColor: SignaturePalette.darkMode.backgroundTop,
            body: SigPurchaseDelivery(
              lines: lines,
              counts: deliveryCounts(lines, before: (_) => 0, after: (_) => 3),
              feedback: _Record(sounds),
              onDone: () => closed++,
            ),
          ),
        ),
      ),
    );
    await decodeAll(tester, find.byType(SigPurchaseDelivery), [
      ResizeImage(AssetImage(ArtAssets.store('delivery_machine')), width: 384),
      SceneBackdrop.image('store_workshop'),
      for (final l in lines) RewardArt.image(l),
      for (final pose in MascotPose.values) ArtAssets.mascotImage(pose),
    ]);
    final total = SigMotion.purchaseDelivery.inMilliseconds;
    expect(total, inInclusiveRange(1500, 2500));
    // Part 2: the three Undos land one by one, ticking the counter.
    final seen = <String>{};
    for (var t = 0; t < total * 0.42; t += 16) {
      await tester.pump(const Duration(milliseconds: 16));
      for (final n in ['1', '2', '3']) {
        if (find.text(n).evaluate().isNotEmpty) seen.add(n);
      }
    }
    for (var t = (total * 0.42).ceil(); t < total * 0.8; t += 16) {
      await tester.pump(const Duration(milliseconds: 16));
      for (final n in ['1', '2', '3']) {
        if (find.text(n).evaluate().isNotEmpty) seen.add(n);
      }
    }
    expect(seen, containsAll(['1', '2', '3']));
    expect(find.text('PURCHASE SUCCESSFUL'), findsOneWidget);
    expect(find.bySemanticsLabel('UNDO now 3'), findsOneWidget);
    await capturePng(tester, _shot, '20_store/delivery');
    // To the end of the run (the capture added no time).
    for (var t = (total * 0.8).ceil(); t <= total + 32; t += 16) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    // The success moment holds before the delivery returns by itself.
    expect(closed, 0, reason: 'PURCHASE SUCCESSFUL stays readable');
    expect(find.text('TAP TO CONTINUE'), findsOneWidget);
    await tester.pump(SigMotion.deliveryHold);
    await tester.pump();
    expect(closed, 1, reason: 'closes once');
    // One cue per item landing.
    expect(sounds.where((s) => s == SigSound.rewardReveal), hasLength(3));
    // A late tap does not close twice.
    await tester.tap(find.byType(SigPurchaseDelivery));
    await tester.pump();
    expect(closed, 1);
  });

  testWidgets('a tap finishes the delivery at once', (tester) async {
    await size(tester, 360, 740);
    final lines = RewardDelta(coins: 0, lives: 5).gains;
    var closed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: SigPurchaseDelivery(
          lines: lines,
          counts: const [],
          onDone: () => closed++,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byType(SigPurchaseDelivery));
    await tester.pump();
    await tester.pump();
    expect(closed, 1);
    expect(tester.takeException(), isNull);
  });
}

class _Record implements SigFeedback {
  _Record(this.sounds);

  final List<SigSound> sounds;

  @override
  void play(SigSound sound) => sounds.add(sound);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
