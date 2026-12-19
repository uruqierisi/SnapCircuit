import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/rewards/reward_art.dart';
import 'package:snap_circuit/features/rewards/sig_reward_reveal.dart';
import 'package:snap_circuit/features/store/sig_confirm_sheet.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';

import '../../helpers/real_fonts.dart';
import '../../helpers/render_png.dart';

final GlobalKey _shot = GlobalKey();

/// Phase 18B store purchase experience.
void main() {
  setUpAll(loadRealFonts);
  final hint = ArtAssets.reward('booster_hint');

  Future<(int, int)> panel(
    WidgetTester tester,
    SignaturePalette p, {
    required int balance,
    String name = '',
  }) async {
    tester.view.physicalSize = const Size(360 * 3, 740 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    var bought = 0;
    var cancelled = 0;
    await tester.pumpWidget(
      RepaintBoundary(
        key: _shot,
        child: MaterialApp(
          home: Scaffold(
            backgroundColor: p.backgroundTop,
            body: Align(
              alignment: Alignment.bottomCenter,
              child: SigConfirmSheet(
                palette: p,
                title: '3 × Hint',
                detail: 'Adds 3 Hints to your boosters.',
                price: 105,
                balance: balance,
                art: Image(
                  image: ResizeImage(AssetImage(hint), width: 320),
                  width: 84,
                  height: 84,
                ),
                onConfirm: () => bought++,
                onCancel: () => cancelled++,
              ),
            ),
          ),
        ),
      ),
    );
    await decodeAll(tester, find.byType(Scaffold), [
      ResizeImage(AssetImage(hint), width: 320),
    ]);
    await tester.pump(const Duration(milliseconds: 300));
    if (name.isNotEmpty) await capturePng(tester, _shot, '07_store/$name');
    return (bought, cancelled);
  }

  for (final p in const [SignaturePalette.light, SignaturePalette.darkMode]) {
    final theme = p.dark ? 'dark' : 'light';

    testWidgets('confirm shows balance, cost and remainder ($theme)', (
      tester,
    ) async {
      await panel(tester, p, balance: 200, name: 'confirm_$theme');
      expect(find.text('CONFIRM PURCHASE'), findsOneWidget);
      expect(find.bySemanticsLabel('YOUR BALANCE 200 coins'), findsOne);
      expect(find.bySemanticsLabel('PRICE 105 coins'), findsOne);
      expect(find.bySemanticsLabel('BALANCE AFTER 95 coins'), findsOne);
      expect(tester.takeException(), isNull);
    });

    testWidgets('short of coins: says how many, offers no purchase '
        '($theme)', (tester) async {
      await panel(tester, p, balance: 30, name: 'insufficient_$theme');
      expect(find.text('NOT ENOUGH COINS'), findsOneWidget);
      expect(find.bySemanticsLabel('STILL NEEDED 75 coins'), findsOne);
      expect(find.textContaining('BUY FOR'), findsNothing);
      expect(find.bySemanticsLabel('BALANCE AFTER -75 coins'), findsNothing);
      await tester.tap(find.text('OK'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('one decision only: a double tap buys once', (tester) async {
    tester.view.physicalSize = const Size(360 * 3, 740 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    var bought = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SigConfirmSheet(
            palette: SignaturePalette.light,
            title: '3 × Hint',
            detail: '',
            price: 105,
            balance: 200,
            onConfirm: () => bought++,
            onCancel: () {},
          ),
        ),
      ),
    );
    await tester.tap(find.text('BUY FOR 105'));
    await tester.tap(find.text('BUY FOR 105'), warnIfMissed: false);
    await tester.pump();
    expect(bought, 1);
  });

  testWidgets('the purchase celebration collects by itself', (tester) async {
    tester.view.physicalSize = const Size(360 * 3, 740 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final delta = RewardDelta(boosters: {BoosterType.hint: 3});
    await tester.pumpWidget(
      RepaintBoundary(
        key: _shot,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => showRewardReveal(
                    context,
                    delta: delta,
                    title: 'PURCHASE COMPLETE',
                    caption: '3 × Hint added to your boosters.',
                    autoCollect: SigMotion.purchaseCelebration,
                  ),
                  child: const Text('buy'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await decodeAll(tester, find.text('buy'), [
      for (final l in delta.gains) RewardArt.image(l),
    ]);
    await tester.tap(find.text('buy'));
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text('×3'), findsOneWidget);
    expect(find.text('3 × Hint added to your boosters.'), findsOneWidget);
    await capturePng(tester, _shot, '07_store/purchase_complete');
    final total =
        SigMotion.purchaseCelebration +
        SigMotion.rewardCollect +
        SigMotion.panelIn;
    expect(total.inMilliseconds, inInclusiveRange(1200, 2600));
    for (var t = 0; t < total.inMilliseconds; t += 16) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.byType(SigRewardReveal), findsNothing);
  });
}
