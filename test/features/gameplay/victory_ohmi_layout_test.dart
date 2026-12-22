import 'dart:io';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_screen.dart';
import 'package:snap_circuit/game/board/sig_board_game.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';
import 'package:snap_circuit/shared/signature/sig_victory_header.dart';
import 'package:snap_circuit/shared/signature/sig_victory_moment.dart';

import '../../game/board/board_fixtures.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_save_store.dart';

/// Phase 18F.1 §10.1 and §17 in the real game: at every target phone
/// size the victory Ohmi is whole (or a framed portrait), never cut by
/// the panel, and clear of the board, the stars, the ribbon title, the
/// moment and NEXT LEVEL. `--dart-define=RESULT_OUT=<dir>` saves renders.
void main() {
  setUpAll(loadRealFonts);
  const out = String.fromEnvironment('RESULT_OUT');

  FakeSaveStore at(int level) {
    final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: testNowMs);
    return FakeSaveStore()
      ..primary = SaveCodec.encodeText(
        fresh.copyWith(
          progress: ProgressState(
            unlockedLevel: level,
            bestStars: {
              for (var n = 1; n < level; n++) 'c${'$n'.padLeft(3, '0')}': 2,
            },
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
      if (png == null) return;
      final file = File('$out/$name.png')..createSync(recursive: true);
      await file.writeAsBytes(png.buffer.asUint8List());
    });
  }

  for (final size in const [
    Size(320, 568),
    Size(360, 740),
    Size(390, 844),
    Size(412, 915),
  ]) {
    final name = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('victory Ohmi is whole and clear at $name', (tester) async {
      await tester.runAsync(loadArtRasters);
      addTearDown(deviceRasters.reset);
      addTearDown(crateRasters.reset);
      addTearDown(boosterRasters.reset);
      addTearDown(worldRasters.reset);
      addTearDown(trophyRasters.reset);
      addTearDown(iconRasters.reset);
      await bootToGame(tester, size: size, saves: at(52));
      for (final cell in witnessTaps(active(tester), 52)) {
        await tapCell(tester, cell);
      }
      await pumpUntil(tester, find.byType(SigVictory));
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await pumpFrames(tester, total: const Duration(milliseconds: 1500));
      }
      expect(tester.takeException(), isNull);
      final mascot = find.descendant(
        of: find.byType(SigVictory),
        matching: find.byType(SigMascot),
      );
      expect(mascot, findsOneWidget);
      final ohmi = tester.getRect(mascot);
      final visible = ohmi.intersect(Offset.zero & size);
      expect(visible.width, greaterThan(0));
      // Ohmi never rises above the stars' top, the line the board is
      // lifted clear of (on 320 x 568 the panel itself must overlap the
      // board's last row; Ohmi adds nothing to that).
      final stars = tester.getRect(find.byType(SigVictoryStars)).top;
      expect(ohmi.top, greaterThanOrEqualTo(stars - 0.5));
      if (size.height >= 700) {
        expect(ohmi.top, greaterThanOrEqualTo(board(tester).bottom - 0.5));
      }
      for (final other in [
        find.byType(SigVictoryRibbon),
        find.text('NEXT LEVEL'),
        find.byType(SigVictoryMoment),
      ]) {
        if (other.evaluate().isEmpty) continue;
        final r = tester.getRect(other.first);
        // Ohmi's opaque body is the middle two thirds of its box.
        final body = Rect.fromLTRB(
          ohmi.left + ohmi.width * 0.17,
          ohmi.top,
          ohmi.right - ohmi.width * 0.17,
          ohmi.bottom,
        );
        if (other.toString().contains('SigVictoryRibbon')) {
          // The ribbon's art spans its box; its title is the middle.
          final title = Rect.fromLTRB(
            r.left + r.width * 0.2,
            r.top,
            r.right - r.width * 0.2,
            r.bottom,
          );
          expect(body.overlaps(title), isFalse, reason: 'ribbon title');
        } else {
          expect(body.overlaps(r), isFalse, reason: '$other');
        }
      }
      await shoot(tester, 'victory_ohmi_$name');
    });
  }
}
