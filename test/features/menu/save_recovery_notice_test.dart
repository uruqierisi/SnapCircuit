import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/menu/sig_save_recovery_notice.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/services/storage/save_repository.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_save_store.dart';

/// Phase 18F.1 §3: a save that cannot be read or migrated never turns
/// into a new player silently, and a restored backup is announced.
void main() {
  const config = EconomyConfig.standard;

  String saveAt(int level, {int coins = 1234}) {
    final fresh = PlayerState.initial(config, nowMs: testNowMs);
    return SaveCodec.encodeText(
      PlayerState(
        progress: ProgressState(unlockedLevel: level, bestStars: {}),
        wallet: Wallet(balance: coins),
        lives: fresh.lives,
      ),
    );
  }

  // celebrateSeeded: the helper would otherwise parse the corrupt text.
  Future<void> boot(WidgetTester tester, FakeSaveStore saves) =>
      bootToMenu(tester, saves: saves, celebrateSeeded: true);

  final restored = find.textContaining('The previous save was restored');
  final newGame = find.textContaining('so a new game started');

  test('only an unusual load has a message', () {
    expect(saveRecoveryMessage(SaveLoadSource.fresh), isNull);
    expect(saveRecoveryMessage(SaveLoadSource.primary), isNull);
    expect(saveRecoveryMessage(SaveLoadSource.backup), isNotNull);
    expect(saveRecoveryMessage(SaveLoadSource.resetAfterCorruption), isNotNull);
  });

  testWidgets('a normal save and a first launch show no notice', (
    tester,
  ) async {
    await bootToMenu(tester, saves: FakeSaveStore()..primary = saveAt(4));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a restored backup is announced once and keeps its progress', (
    tester,
  ) async {
    final saves = FakeSaveStore()
      ..primary = '{"saveVersion": 12, "progress": '
      ..backup = saveAt(7, coins: 900);
    await boot(tester, saves);
    expect(restored, findsOneWidget);
    expect(player(tester).progress.unlockedLevel, 7);
    expect(player(tester).wallet.balance, 900);
    await tester.tap(find.text('OK'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(restored, findsNothing);
  });

  testWidgets('the notice also leaves by itself', (tester) async {
    final saves = FakeSaveStore()
      ..primary = 'not json'
      ..backup = saveAt(3);
    await boot(tester, saves);
    expect(restored, findsOneWidget);
    await pumpFrames(tester, total: const Duration(seconds: 13));
    expect(restored, findsNothing);
  });

  testWidgets('an unreadable save is kept aside and the new game is '
      'announced', (tester) async {
    final saves = FakeSaveStore()..primary = 'not json';
    await boot(tester, saves);
    expect(newGame, findsOneWidget);
    expect(saves.quarantined, ['not json']);
  });

  testWidgets('a save from a newer version (a downgrade) is never read as '
      'a new player silently', (tester) async {
    const newer = '{"saveVersion": 99}';
    final saves = FakeSaveStore()..primary = newer;
    await boot(tester, saves);
    expect(newGame, findsOneWidget);
    expect(saves.quarantined, [newer]);
  });
}
