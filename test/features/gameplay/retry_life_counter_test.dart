import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/shared/signature/sig_failure.dart';
import 'package:snap_circuit/shared/signature/sig_hud.dart';
import 'package:snap_circuit/shared/signature/sig_life_row.dart';

import '../../game/board/board_fixtures.dart';
import '../../helpers/fake_settings_storage.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_save_store.dart';

/// Phase 18F.1 §7: the Out of Moves panel said "4 of 5 left", then
/// "5 of 5 left" while Retry was being saved, then "4 of 5" again
/// (showcase 02:01.5). Every frame of the retry is sampled here with a
/// slow save, so the frames drawn before the save lands are checked too.
void main() {
  setUpAll(loadRealFonts);

  Future<FakeSaveStore> boot(
    WidgetTester tester, {
    required int lives,
    bool still = false,
    String theme = 'dark',
  }) async {
    final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: testNowMs);
    final store = FakeSaveStore()
      ..primary = SaveCodec.encodeText(
        fresh.copyWith(
          lives: LivesState(count: lives, regenAnchorMs: testNowMs),
        ),
      );
    await bootToGame(
      tester,
      saves: store,
      storage: FakeSettingsStorage({
        'settings.theme_mode': theme,
        if (still) PreferencesController.reducedMotionKey: 'true',
      }),
    );
    final s = active(tester);
    final cell = spinnable(s, avoid: witnessTaps(s, 1).toSet());
    for (var i = 0; i < s.moveBudget; i++) {
      await tapCell(tester, cell);
    }
    await pumpUntil(tester, find.byType(SigFailure));
    await pumpFrames(tester);
    return store;
  }

  /// What one frame shows: the panel line, its hearts, the HUD count.
  ({String? line, int? panel, int hud}) frame(WidgetTester tester) {
    final lines = find.textContaining(RegExp(r'^Retry |No lives left'));
    final rows = find.byType(SigLifeRow);
    return (
      line: lines.evaluate().isEmpty
          ? null
          : (tester.widget<Text>(lines.first).data),
      panel: rows.evaluate().isEmpty
          ? null
          : tester.widget<SigLifeRow>(rows.first).lives,
      hud: tester.widget<SigHud>(find.byType(SigHud)).data.lives,
    );
  }

  /// Taps Retry with a slow save, then samples every frame until the
  /// level restarts. Returns the frames seen.
  Future<List<({String? line, int? panel, int hud})>> retryFrames(
    WidgetTester tester,
    FakeSaveStore store,
  ) async {
    final seen = [frame(tester)];
    store.writeGate = Completer<void>();
    await tester.tap(find.text('RETRY'));
    // Frames drawn while the failed attempt is still being saved.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      seen.add(frame(tester));
    }
    store.writeGate!.complete();
    store.writeGate = null;
    for (
      var i = 0;
      i < 120 && find.byType(SigFailure).evaluate().isNotEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 16));
      seen.add(frame(tester));
    }
    await pumpFrames(tester, total: const Duration(milliseconds: 400));
    seen.add(frame(tester));
    return seen;
  }

  void expectSteady(
    List<({String? line, int? panel, int hud})> seen,
    int before,
  ) {
    final expectedLine = before == 1
        ? 'Retry uses your last life  ·  then wait for a refill'
        : 'Retry uses 1 life  ·  ${before - 1} of 5 left afterwards';
    for (final (i, f) in seen.indexed) {
      if (f.line != null) {
        expect(f.line, expectedLine, reason: 'panel text at frame $i');
      }
      if (f.panel != null) {
        expect(f.panel, before, reason: 'panel hearts at frame $i');
      }
      expect(f.hud, lessThanOrEqualTo(before), reason: 'HUD at frame $i');
      if (i > 0) {
        expect(
          f.hud,
          lessThanOrEqualTo(seen[i - 1].hud),
          reason: 'HUD went back up at frame $i: ${seen[i - 1].hud}→${f.hud}',
        );
      }
    }
    expect(seen.first.hud, before);
  }

  for (final lives in const [5, 4, 2]) {
    testWidgets('retry with $lives lives never shows another count', (
      tester,
    ) async {
      final store = await boot(tester, lives: lives);
      final seen = await retryFrames(tester, store);
      expectSteady(seen, lives);
      expect(player(tester).lives.count, lives - 1, reason: 'one life, once');
      expect(seen.last.hud, lives - 1);
      expect(find.byType(SigFailure), findsNothing, reason: 'level restarted');
    });
  }

  testWidgets('retry on the last life holds 1 until Out of Lives', (
    tester,
  ) async {
    final store = await boot(tester, lives: 1);
    final seen = await retryFrames(tester, store);
    expectSteady(seen, 1);
    await pumpUntil(tester, find.text('OUT OF LIVES'));
    expect(player(tester).lives.count, 0);
  });

  testWidgets('reduced motion and light theme: same steady counts', (
    tester,
  ) async {
    final store = await boot(tester, lives: 5, still: true, theme: 'light');
    final seen = await retryFrames(tester, store);
    expectSteady(seen, 5);
    expect(player(tester).lives.count, 4);
  });

  testWidgets('rapid repeated Retry taps spend exactly one life', (
    tester,
  ) async {
    final store = await boot(tester, lives: 5);
    store.writeGate = Completer<void>();
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('RETRY'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 30));
      expect(
        frame(tester).line,
        'Retry uses 1 life  ·  4 of 5 left afterwards',
      );
    }
    store.writeGate!.complete();
    store.writeGate = null;
    await pumpFrames(tester, total: const Duration(seconds: 2));
    expect(player(tester).lives.count, 4);
    expect(store.writes, greaterThan(0));
  });

  testWidgets('a failed save returns to Out of Moves with Retry usable', (
    tester,
  ) async {
    final store = await boot(tester, lives: 5);
    store.failWrites = true;
    await tester.tap(find.text('RETRY'));
    await pumpFrames(tester, total: const Duration(milliseconds: 600));
    expect(find.byType(SigFailure), findsOneWidget);
    expect(frame(tester).line, 'Retry uses 1 life  ·  4 of 5 left afterwards');
    store.failWrites = false;
    // The "Could not save progress" snackbar covers Retry until it hides.
    await pumpFrames(tester, total: const Duration(seconds: 6));
    await tester.tap(find.text('RETRY'));
    await pumpFrames(tester, total: const Duration(seconds: 2));
    expect(find.byType(SigFailure), findsNothing);
    expect(player(tester).lives.count, 4, reason: 'paid once in total');
  });

  testWidgets('backgrounding mid-retry keeps the counts and pays once', (
    tester,
  ) async {
    final store = await boot(tester, lives: 3);
    store.writeGate = Completer<void>();
    await tester.tap(find.text('RETRY'));
    await tester.pump(const Duration(milliseconds: 50));
    for (final s in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump(const Duration(milliseconds: 50));
    expect(frame(tester).line, 'Retry uses 1 life  ·  2 of 5 left afterwards');
    for (final s in const [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    store.writeGate!.complete();
    store.writeGate = null;
    await pumpFrames(tester, total: const Duration(seconds: 2));
    expect(player(tester).lives.count, 2);
  });
}
