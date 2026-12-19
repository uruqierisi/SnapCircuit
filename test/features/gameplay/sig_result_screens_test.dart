import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_screen.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/shared/signature/sig_boosters.dart';
import 'package:snap_circuit/shared/signature/sig_failure.dart';
import 'package:snap_circuit/shared/signature/sig_hud.dart';
import 'package:snap_circuit/shared/signature/sig_life_row.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';

import '../../game/board/board_fixtures.dart';
import '../../helpers/fake_settings_storage.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/render_png.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_save_store.dart';

/// The victory and Out of Moves panels as the player sees them (Phase
/// 18.11 owner review): the real app on a seeded save, played with real
/// taps, the board and HUD still behind the panel. Every number on the
/// panels is checked against the game state. With
/// `--dart-define=RESULT_OUT=<dir>` each full screen is written as a PNG.
void main() {
  const out = String.fromEnvironment('RESULT_OUT');
  setUpAll(loadRealFonts);

  FakeSaveStore at(int level, {int lives = 5}) {
    final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: testNowMs);
    final ids = [for (var n = 1; n < level; n++) 'c${'$n'.padLeft(3, '0')}'];
    return FakeSaveStore()
      ..primary = SaveCodec.encodeText(
        fresh.copyWith(
          progress: ProgressState(
            unlockedLevel: level,
            bestStars: {for (final id in ids) id: 2},
          ),
          lives: LivesState(count: lives, regenAnchorMs: testNowMs),
        ),
      );
  }

  Future<void> boot(
    WidgetTester tester,
    int level,
    bool dark,
    int lives, {
    Size size = const Size(393, 851),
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
      size: size,
      saves: at(level, lives: lives),
      storage: FakeSettingsStorage({
        ThemeModeController.storageKey: dark ? 'dark' : 'light',
      }),
    );
  }

  /// Lets real image decoding finish, then settles the timeline.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await pumpFrames(tester, total: const Duration(milliseconds: 1500));
    }
  }

  void expectFullScreen(WidgetTester tester) {
    // The panel sits over the real board and HUD, never alone.
    expect(find.byType(SigHud), findsOneWidget);
    expect(gameFinder(), findsOneWidget);
    expect(find.byType(SigToolbar), findsOneWidget);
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

  // Levels by real classification: 45 is Normal, 80 advanced (Hard),
  // 95 expert (Super Hard).
  for (final (n, title) in const [
    (45, 'LEVEL 45 COMPLETE'),
    (80, 'HARD LEVEL COMPLETE'),
    (95, 'SUPER HARD LEVEL COMPLETE'),
  ]) {
    for (final dark in [false, true]) {
      final theme = dark ? 'dark' : 'light';
      testWidgets('victory at level $n shows the real result ($theme)', (
        tester,
      ) async {
        await boot(tester, n, dark, 5);
        final s = active(tester);
        final taps = witnessTaps(s, n);
        for (final cell in taps) {
          await tapCell(tester, cell);
        }
        await pumpUntil(tester, find.byType(SigVictory));
        await settle(tester);
        expect(tester.takeException(), isNull);
        expectFullScreen(tester);
        expect(find.text(title), findsOneWidget);
        // Moves are the taps actually made, out of the level's budget.
        expect(
          find.text('${taps.length} / ${level(n).moveBudget}'),
          findsOneWidget,
        );
        final v = tester.widget<SigVictory>(find.byType(SigVictory));
        expect(v.movesUsed, taps.length);
        expect(v.goals.every((g) => g.powered), isTrue);
        await shoot(tester, 'victory_${n}_$theme');
      });
    }
  }

  // Part 2 §7: on a small phone the CIRCUIT COMPLETE plate sits over the
  // board above the rising panel, never on it.
  testWidgets('circuit complete stays above the victory panel at 320', (
    tester,
  ) async {
    const size = Size(320, 568);
    await boot(tester, 95, true, 5, size: size);
    await decodeAll(tester, find.byType(SigGameplayScreen), [
      ArtAssets.superHardCrest,
    ]);
    for (final cell in witnessTaps(active(tester), 95)) {
      await tapCell(tester, cell);
    }
    await pumpUntil(tester, find.byType(SigVictory));
    await pumpFrames(tester, total: const Duration(milliseconds: 400));
    final plate = find.text('CIRCUIT COMPLETE');
    expect(plate, findsOneWidget);
    await shoot(tester, 'circuit_complete_320');
    const panelTop = 568 - SigVictory.panelHeight - SigVictory.starOverhang;
    expect(tester.getRect(plate).bottom, lessThanOrEqualTo(panelTop));
    expect(tester.takeException(), isNull);
  });

  for (final dark in [false, true]) {
    final theme = dark ? 'dark' : 'light';
    testWidgets('Out of Moves at level 45 shows the real state ($theme)', (
      tester,
    ) async {
      await boot(tester, 45, dark, 4);
      final s = active(tester);
      final cell = spinnable(s, avoid: witnessTaps(s, 45).toSet());
      for (var i = 0; i < s.moveBudget; i++) {
        await tapCell(tester, cell);
      }
      await pumpUntil(tester, find.byType(SigFailure));
      await settle(tester);
      expect(tester.takeException(), isNull);
      expectFullScreen(tester);
      final now = active(tester);
      final required = [
        for (final r in now.puzzle.receivers)
          if (r.required) r,
      ];
      final done = required
          .where(
            (r) => now.analysis.receiverState(r.id) == ReceiverState.powered,
          )
          .length;
      expect(required, isNotEmpty);
      expect(
        find.textContaining('$done of ${required.length} devices powered'),
        findsOneWidget,
      );
      // Hearts show the lives now; the line says what Retry leaves.
      expect(player(tester).lives.count, 4);
      expect(tester.widget<SigLifeRow>(find.byType(SigLifeRow)).lives, 4);
      expect(
        find.text('Retry uses 1 life  ·  3 of 5 left afterwards'),
        findsOneWidget,
      );
      await shoot(tester, 'failure_45_$theme');
    });
  }
}
