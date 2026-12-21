import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/shared/signature/sig_hud.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';

import '../../game/board/board_fixtures.dart';
import '../../helpers/fake_settings_storage.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_save_store.dart';

/// Phase 18F P0 (owner report, level 52): from the winning tap to the
/// end of the victory sequence the HUD coin counter starts at the pre-win
/// balance, never decreases, and ends on the saved balance. The reward
/// itself is saved exactly once, before the animation.
void main() {
  setUpAll(loadRealFonts);
  String id(int n) => 'c${'$n'.padLeft(3, '0')}';

  FakeSaveStore saves(int level, {Map<String, int> paid = const {}}) {
    final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: testNowMs);
    return FakeSaveStore()
      ..primary = SaveCodec.encodeText(
        fresh.copyWith(
          progress: ProgressState(
            unlockedLevel: level,
            bestStars: {for (var n = 1; n < level; n++) id(n): 2},
            rewardedStars: paid,
          ),
          lives: LivesState(count: 5, regenAnchorMs: testNowMs),
        ),
      );
  }

  int hudCoins(WidgetTester tester) =>
      tester.widget<SigHud>(find.byType(SigHud)).data.coins;

  Future<List<int>> winAndWatch(
    WidgetTester tester,
    int n, {
    bool skip = false,
  }) async {
    final taps = witnessTaps(active(tester), n);
    for (final cell in taps.take(taps.length - 1)) {
      await tapCell(tester, cell);
    }
    final seen = <int>[hudCoins(tester)];
    await tapCell(tester, taps.last);
    var skipped = false;
    for (var i = 0; i < 400; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      seen.add(hudCoins(tester));
      if (skip && !skipped && find.byType(SigVictory).evaluate().isNotEmpty) {
        await tester.tapAt(const Offset(196, 200));
        skipped = true;
      }
    }
    return seen;
  }

  Future<void> boot(
    WidgetTester tester,
    FakeSaveStore store, {
    bool still = false,
  }) async {
    await tester.runAsync(loadArtRasters);
    addTearDown(deviceRasters.reset);
    addTearDown(crateRasters.reset);
    addTearDown(boosterRasters.reset);
    addTearDown(worldRasters.reset);
    addTearDown(trophyRasters.reset);
    addTearDown(iconRasters.reset);
    await bootToGame(
      tester,
      size: const Size(393, 851),
      saves: store,
      storage: FakeSettingsStorage({
        if (still) PreferencesController.reducedMotionKey: 'true',
      }),
    );
  }

  void expectMonotone(List<int> seen, int start, int end) {
    expect(seen.first, start);
    expect(seen.last, end);
    for (var i = 1; i < seen.length; i++) {
      expect(
        seen[i],
        greaterThanOrEqualTo(seen[i - 1]),
        reason: 'counter fell from ${seen[i - 1]} to ${seen[i]} at frame $i',
      );
    }
  }

  testWidgets('first win: counter holds, then rises once to the reward', (
    tester,
  ) async {
    await boot(tester, saves(52));
    final start = player(tester).wallet.balance;
    final seen = await winAndWatch(tester, 52);
    final end = player(tester).wallet.balance;
    expect(end, greaterThan(start));
    expectMonotone(seen, start, end);
    // Never shows the full balance before the coins start to fly.
    final firstEnd = seen.indexOf(end);
    expect(seen.sublist(0, firstEnd).every((c) => c < end), isTrue);
  });

  testWidgets('skipping the sequence lands on the saved balance', (
    tester,
  ) async {
    await boot(tester, saves(52));
    final start = player(tester).wallet.balance;
    final seen = await winAndWatch(tester, 52, skip: true);
    expectMonotone(seen, start, player(tester).wallet.balance);
  });

  testWidgets('a replay already paid for keeps the counter still', (
    tester,
  ) async {
    await boot(tester, saves(52, paid: {id(52): 3}));
    final start = player(tester).wallet.balance;
    final seen = await winAndWatch(tester, 52);
    expect(player(tester).wallet.balance, start);
    expect(seen.toSet(), {start});
  });

  testWidgets('reduced motion: no early reward, no rollback', (tester) async {
    await boot(tester, saves(52), still: true);
    final start = player(tester).wallet.balance;
    final seen = await winAndWatch(tester, 52);
    expectMonotone(seen, start, player(tester).wallet.balance);
  });

  testWidgets('NEXT tapped twice starts level 53 once with the full '
      'balance', (tester) async {
    await boot(tester, saves(52));
    final start = player(tester).wallet.balance;
    for (final cell in witnessTaps(active(tester), 52)) {
      await tapCell(tester, cell);
    }
    await pumpUntil(tester, find.text('NEXT LEVEL'));
    final saved = player(tester).wallet.balance;
    expect(saved, greaterThan(start));
    await pumpFrames(tester, total: const Duration(seconds: 4));
    // A fast player taps NEXT LEVEL twice in a row.
    await tester.tap(find.text('NEXT LEVEL'));
    await tester.pump(const Duration(milliseconds: 16));
    if (find.text('NEXT LEVEL').evaluate().isNotEmpty) {
      await tester.tap(find.text('NEXT LEVEL'), warnIfMissed: false);
    }
    for (var i = 0; i < 300; i++) {
      if (player(tester).active?.levelId == 'c053') break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await pumpFrames(tester, total: const Duration(milliseconds: 600));
    expect(player(tester).wallet.balance, saved);
    expect(hudCoins(tester), saved);
    expect(player(tester).active?.levelId, 'c053');
  });
}
