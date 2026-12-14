import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/cosmetics/sig_look_unlocked.dart';
import 'package:snap_circuit/features/cosmetics/sig_looks.dart';
import 'package:snap_circuit/features/store/sig_confirm_sheet.dart';
import 'package:snap_circuit/game/cosmetics/cosmetic_catalog.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_save_store.dart';

/// The Looks shop end to end (Phase 17.9): confirm, pay once, celebrate,
/// equip and unequip, all saved.
void main() {
  setUpAll(loadRealFonts);

  FakeSaveStore rich(int level, int coins) {
    final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: testNowMs);
    return FakeSaveStore()
      ..primary = SaveCodec.encodeText(
        fresh.copyWith(
          progress: ProgressState(unlockedLevel: level, bestStars: const {}),
          wallet: Wallet(balance: coins),
        ),
      );
  }

  Future<void> tap(WidgetTester tester, Object label) async {
    final finder = label is RegExp
        ? find.bySemanticsLabel(label)
        : find.bySemanticsLabel(label as String);
    await tester.tap(finder.first);
    await pumpFrames(tester, total: const Duration(seconds: 1));
  }

  Future<void> openLooks(WidgetTester tester) async {
    await tap(tester, 'STORE tab');
    await tap(tester, RegExp('^Looks shop'));
    expect(find.byType(SigLooks), findsOneWidget);
  }

  testWidgets('buying a look pays once, celebrates and equips it', (
    tester,
  ) async {
    await bootToMenu(tester, saves: rich(60, 2000));
    await openLooks(tester);
    await tap(tester, RegExp('^Profile frames'));
    final frame = CosmeticCatalog.frames.first;
    await tap(tester, '${frame.name}, 500 coins');
    await tester.tap(find.text('BUY · 500'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.byType(SigConfirmSheet), findsOneWidget);
    expect(player(tester).wallet.balance, 2000, reason: 'not yet charged');
    await tester.tap(find.text('BUY FOR 500'));
    await pumpFrames(tester, total: const Duration(seconds: 2));
    expect(find.byType(SigLookUnlocked), findsOneWidget);
    expect(player(tester).wallet.balance, 1500);
    expect(
      player(tester).cosmetics.equippedIn(CosmeticCategory.frame),
      frame.id,
    );
    await tester.tap(find.text('GREAT'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.byType(SigLookUnlocked), findsNothing);

    // Owned now: the sheet offers UNEQUIP, never a second purchase.
    await tap(tester, '${frame.name}, equipped');
    expect(find.text('BUY · 500'), findsNothing);
    await tester.tap(find.text('UNEQUIP'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(player(tester).cosmetics.equippedIn(CosmeticCategory.frame), null);
    expect(player(tester).wallet.balance, 1500);
    await tap(tester, '${frame.name}, owned');
    await tester.tap(find.text('EQUIP'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(
      player(tester).cosmetics.equippedIn(CosmeticCategory.frame),
      frame.id,
    );
  });

  testWidgets('locked and unaffordable looks explain themselves', (
    tester,
  ) async {
    await bootToMenu(tester, saves: rich(30, 600));
    await openLooks(tester);
    await tap(tester, RegExp('^Board themes'));
    final board = CosmeticCatalog.boards.first;
    await tap(tester, '${board.name}, unlocks at level 100');
    expect(find.text('UNLOCKS AT LEVEL 100'), findsOneWidget);
    expect(find.textContaining('BUY'), findsNothing);
  });
}
