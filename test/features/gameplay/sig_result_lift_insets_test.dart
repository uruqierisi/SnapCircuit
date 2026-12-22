import 'package:flame/game.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/board/sig_board_game.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/shared/signature/sig_failure.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_result_lift.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';
import 'package:snap_circuit/shared/signature/sig_victory_moment.dart';
import 'package:snap_circuit/shared/signature/sig_victory_ohmi.dart';

import '../../game/board/board_fixtures.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_save_store.dart';

/// Phase 18 emulator QA: on a phone with a status bar and a bottom inset
/// the victory stars sat over the board's last row. The lift read the
/// insets inside the SafeArea, where they are zero. With real insets the
/// board must end above the stars (victory) and the panel (failure).
void main() {
  setUpAll(loadRealFonts);

  FakeSaveStore at(int level) {
    final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: testNowMs);
    final ids = [for (var n = 1; n < level; n++) 'c${'$n'.padLeft(3, '0')}'];
    return FakeSaveStore()
      ..primary = SaveCodec.encodeText(
        fresh.copyWith(
          progress: ProgressState(
            unlockedLevel: level,
            bestStars: {for (final id in ids) id: 2},
          ),
        ),
      );
  }

  Rect board(WidgetTester tester) {
    final widget = gameFinder();
    final game = tester.widget<GameWidget<SigBoardGame>>(widget).game!;
    final box = tester.renderObject<RenderBox>(widget);
    final a = game.layout.assembly;
    return Rect.fromPoints(
      box.localToGlobal(a.topLeft),
      box.localToGlobal(a.bottomRight),
    );
  }

  // The emulator (411 × 923 dp, 52 dp status bar, 24 dp gesture bar) and
  // a 360 dp phone with a 3-button bar.
  for (final (size, top, bottom) in const [
    (Size(411, 923), 52.0, 24.0),
    (Size(360, 800), 30.0, 48.0),
  ]) {
    final name = '${size.width.toInt()}×${size.height.toInt()}';

    Future<void> boot(WidgetTester tester, int level) async {
      tester.view.padding = FakeViewPadding(top: top, bottom: bottom);
      tester.view.viewPadding = FakeViewPadding(top: top, bottom: bottom);
      await bootToGame(tester, size: size, saves: at(level));
    }

    for (final n in const [80, 95]) {
      testWidgets('victory at $n leaves the board above the stars ($name)', (
        tester,
      ) async {
        await boot(tester, n);
        for (final cell in witnessTaps(active(tester), n)) {
          await tapCell(tester, cell);
        }
        await pumpUntil(tester, find.byType(SigVictory));
        await pumpFrames(tester, total: const Duration(seconds: 3));
        final stars = tester.getRect(find.byType(SigVictory)).top;
        // Phase 18B: Ohmi's whole hop envelope stays below the board.
        final ohmi = tester.getRect(
          find.descendant(
            of: find.byType(SigVictory),
            matching: find.byType(SigMascot),
          ),
        );
        final travel = ohmi.height * SigVictoryOhmi.travel;
        expect(ohmi.top - travel, greaterThanOrEqualTo(board(tester).bottom));
        // Phase 18F.1 §10.1: never cut by the panel; whole or framed.
        expect(ohmi.left, greaterThanOrEqualTo(-ohmi.width * 0.2));
        expect(
          board(tester).bottom,
          lessThanOrEqualTo(stars - SigResultLift.gap + 0.5),
        );
        // Phase 18F.1 §9.2: the moment (headline, meter) sits in its own
        // band, never over a tile or a device, and above the stars.
        final moment = tester.getRect(find.byType(SigVictoryMoment));
        expect(moment.top, greaterThanOrEqualTo(board(tester).bottom - 0.5));
        expect(moment.bottom, lessThanOrEqualTo(stars + 0.5));
      });
    }

    testWidgets('Out of Moves leaves the board above the panel ($name)', (
      tester,
    ) async {
      await boot(tester, 95);
      final s = active(tester);
      final cell = spinnable(s, avoid: witnessTaps(s, 95).toSet());
      for (var i = 0; i < s.moveBudget; i++) {
        await tapCell(tester, cell);
      }
      await pumpUntil(tester, find.byType(SigFailure));
      await pumpFrames(tester, total: const Duration(seconds: 2));
      final panel = tester.getRect(find.byType(SigFailure)).top;
      expect(
        board(tester).bottom,
        lessThanOrEqualTo(panel - SigResultLift.gap + 0.5),
      );
      // Phase 18B (L140): the worried Ohmi, at the top of its hover, stays
      // off every tile and device.
      final ohmi = tester.getRect(
        find.descendant(
          of: find.byType(SigFailure),
          matching: find.byType(SigMascot),
        ),
      );
      const hover = SigFailure.mascotHeight * 0.012;
      expect(ohmi.top - hover, greaterThanOrEqualTo(board(tester).bottom));
      // Phase 18C Part 2: Ohmi sits inside the panel's header.
      expect(ohmi.top - hover, greaterThanOrEqualTo(panel));
    });
  }
}
