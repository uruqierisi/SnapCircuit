import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_screen.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/shared/signature/sig_boosters.dart';
import 'package:snap_circuit/shared/signature/sig_hud.dart';

import '../../game/board/board_fixtures.dart';
import '../../helpers/fake_settings_storage.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_save_store.dart';

/// HUD and board readability on the large boards (Phase 18.11, GDD §13):
/// 5×5, 6×6 and 7×7 levels on a small and a tall phone, both themes, at
/// the start and with two moves left. The HUD, the board and the booster
/// tray never overlap. With `--dart-define=HUD_OUT=<dir>` each state is
/// written as a PNG (host render).
void main() {
  const out = String.fromEnvironment('HUD_OUT');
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

  Future<void> shoot(WidgetTester tester, String name) async {
    if (out.isEmpty) return;
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find
          .ancestor(
            of: find.byType(SigGameplayScreen),
            matching: find.byType(RepaintBoundary),
          )
          .first,
    );
    await tester.runAsync(() async {
      final img = await boundary.toImage(pixelRatio: 2);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      final file = File('$out/$name.png')..createSync(recursive: true);
      await file.writeAsBytes(png!.buffer.asUint8List());
    });
  }

  Size size(WidgetTester tester) =>
      tester.getSize(find.byType(SigGameplayScreen));

  void expectApart(WidgetTester tester) {
    final hud = tester.getRect(find.byType(SigHud));
    final board = tester.getRect(gameFinder());
    final tray = tester.getRect(find.byType(SigToolbar));
    expect(hud.bottom, lessThanOrEqualTo(board.top + 0.5), reason: 'HUD');
    expect(tray.top, greaterThanOrEqualTo(board.bottom - 0.5), reason: 'tray');
    expect(board.width, greaterThan(size(tester).width * 0.9));
  }

  for (final (level, grid) in const [(45, 5), (80, 6), (95, 7)]) {
    for (final size in const [Size(360, 740), Size(412, 915)]) {
      for (final dark in [false, true]) {
        final name =
            'hud_${grid}x${grid}_${size.width.round()}_'
            '${dark ? 'dark' : 'light'}';
        testWidgets(name, (tester) async {
          await bootToGame(
            tester,
            size: size,
            saves: at(level),
            storage: FakeSettingsStorage({
              ThemeModeController.storageKey: dark ? 'dark' : 'light',
            }),
          );
          final s = active(tester);
          expect(s.puzzle.board.rows, grid);
          expect(tester.takeException(), isNull);
          expectApart(tester);
          await shoot(tester, '${name}_start');

          // Spend all but two moves on a tile the solution never needs.
          final cell = spinnable(s, avoid: witnessTaps(s, level).toSet());
          for (var i = 0; i < s.moveBudget - 2; i++) {
            await tapCell(tester, cell);
          }
          await pumpFrames(tester, total: const Duration(milliseconds: 600));
          expect(active(tester).moveBudget - active(tester).movesUsed, 2);
          expect(tester.takeException(), isNull);
          expectApart(tester);
          await shoot(tester, '${name}_lowmoves');
        });
      }
    }
  }
}
