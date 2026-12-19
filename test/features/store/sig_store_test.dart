import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/profile/sig_profile.dart';
import 'package:snap_circuit/features/progression/sig_device_detail.dart';
import 'package:snap_circuit/features/store/sig_confirm_sheet.dart';
import 'package:snap_circuit/features/store/sig_purchase_delivery.dart';
import 'package:snap_circuit/features/store/sig_store.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';

import '../../game/board/board_fixtures.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';

Future<void> _tap(WidgetTester tester, Object label) async {
  await tester.tap(
    label is RegExp
        ? find.bySemanticsLabel(label)
        : find.bySemanticsLabel(label as String),
  );
  await pumpFrames(tester, total: const Duration(seconds: 1));
}

void main() {
  setUpAll(loadRealFonts);

  testWidgets('a confirmed pack is paid, stocked and saved', (tester) async {
    await bootToMenu(tester, saves: seededSaves(20));
    await _tap(tester, 'STORE tab');
    expect(find.byType(SigStore), findsOneWidget);
    expect(find.text('No real-money purchases in this version.'), findsOne);

    await _tap(tester, 'Buy 3 × Hint for 105 coins');
    expect(find.byType(SigConfirmSheet), findsOneWidget);
    expect(player(tester).wallet.balance, 200, reason: 'not yet charged');
    await tester.tap(find.text('BUY FOR 105'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(player(tester).wallet.balance, 95);
    expect(player(tester).inventory.count(BoosterType.hint), 3);
    expect(player(tester).profile.stats.purchases, 1);
    // The Workshop delivery shows what arrived, then the inventory note.
    expect(find.byType(SigPurchaseDelivery), findsOneWidget);
    await pumpFrames(tester, total: const Duration(milliseconds: 500));
    expect(find.text('PURCHASE SUCCESSFUL'), findsOneWidget);
    expect(find.bySemanticsLabel('HINT now 3'), findsOneWidget);
    await pumpFrames(tester, total: const Duration(seconds: 2));
    // PURCHASE SUCCESSFUL holds, then the delivery returns by itself.
    expect(find.byType(SigPurchaseDelivery), findsOneWidget);
    await pumpFrames(tester, total: SigMotion.deliveryHold);
    expect(find.byType(SigPurchaseDelivery), findsNothing);
    // Part 2: the delivery is the success message; no snackbar repeats
    // it, but screen readers still hear it.
    expect(find.byType(SnackBar), findsNothing);
    expect(
      tester.takeAnnouncements().map((a) => a.message),
      contains('3 Hints added to your boosters.'),
    );
    expect(player(tester).wallet.balance, 95, reason: 'charged once');
    expect(player(tester).inventory.count(BoosterType.hint), 3);
  });

  testWidgets('cancel charges nothing; locked and full say why', (
    tester,
  ) async {
    await bootToMenu(tester, saves: seededSaves(10));
    await _tap(tester, 'STORE tab');
    await _tap(tester, 'Buy 3 × Undo for 40 coins');
    await tester.tap(find.text('CANCEL'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(player(tester).wallet.balance, 200);
    expect(player(tester).inventory.count(BoosterType.undo), 0);

    expect(find.bySemanticsLabel('2 × Hammer LOCKED'), findsOneWidget);
    expect(find.text('Unlocks at level 12'), findsOneWidget);
    expect(find.bySemanticsLabel('Refill lives FULL'), findsOneWidget);
  });

  testWidgets('the profile shows real numbers and sets a collected badge', (
    tester,
  ) async {
    await bootToMenu(
      tester,
      saves: seededSaves(11, bestStars: {level(10).id: 3, level(1).id: 2}),
    );
    await _tap(tester, 'Profile');
    expect(find.byType(SigProfile), findsOneWidget);
    expect(find.bySemanticsLabel('STARS 5/300'), findsOneWidget);
    expect(find.bySemanticsLabel('LEVELS 2/100'), findsOneWidget);
    expect(find.bySemanticsLabel('3-STAR LEVELS 1'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Rank Apprentice, 25 stars to Technician'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Badge Mini Robot'), findsNothing);
    await tester.scrollUntilVisible(
      find.bySemanticsLabel('Badge Basic Lamp'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await _tap(tester, 'Badge Basic Lamp');
    expect(player(tester).profile.badge, DeviceModel.lamp);
  });

  testWidgets('a locked device explains itself; a collected one can badge', (
    tester,
  ) async {
    await bootToMenu(
      tester,
      saves: seededSaves(11, bestStars: {level(10).id: 1}),
    );
    await _tap(tester, 'DEVICES tab, 1 NEW');
    await _tap(tester, RegExp('^Mini Robot, unlocks at lv'));
    expect(find.byType(SigDeviceDetail), findsOneWidget);
    expect(find.textContaining('TO COLLECT'), findsOneWidget);
    // Its text sits on a Material (no debug underline styling).
    final text = tester.element(find.textContaining('TO COLLECT'));
    expect(Material.maybeOf(text), isNotNull);
    expect(find.text('USE AS BADGE'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Back'));
    await pumpFrames(tester, total: const Duration(seconds: 1));

    await _tap(tester, 'Basic Lamp, unlocked, new');
    await tester.tap(find.text('USE AS BADGE'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(player(tester).profile.badge, DeviceModel.lamp);
    expect(find.text('YOUR PROFILE BADGE'), findsOneWidget);
  });
}
