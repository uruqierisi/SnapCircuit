import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/shared/signature/sig_failure.dart';
import 'package:snap_circuit/shared/signature/sig_life_row.dart';
import 'package:snap_circuit/shared/signature/sig_recovery_tile.dart';

import '../../game/board/board_fixtures.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/render_png.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_save_store.dart';

/// Phase 18.11 failure experience. With `--dart-define=FAILURE_OUT=<dir>`
/// the panel is also written as PNGs (host render, a design aid).
void main() {
  const out = String.fromEnvironment('FAILURE_OUT');
  setUpAll(loadRealFonts);

  Future<void> exhaust(WidgetTester tester) async {
    final s = active(tester);
    final cell = spinnable(s, avoid: witnessTaps(s, 1).toSet());
    for (var i = 0; i < s.moveBudget; i++) {
      await tapCell(tester, cell);
    }
  }

  testWidgets('a double tap on Retry spends exactly one life', (tester) async {
    await bootToGame(tester);
    final lives = player(tester).lives.count;
    await exhaust(tester);
    await pumpUntil(tester, find.byType(SigFailure));
    await pumpFrames(tester);

    // The panel shows the real hearts before anything is spent.
    final row = tester.widget<SigLifeRow>(find.byType(SigLifeRow));
    expect((row.lives, row.crack), (lives, 0));

    await tester.tap(find.text('RETRY'));
    await tester.tap(find.text('RETRY'), warnIfMissed: false);
    await pumpFrames(tester, total: const Duration(milliseconds: 300));
    expect(player(tester).lives.count, lives - 1);
    await pumpFrames(tester, total: const Duration(seconds: 2));
    expect(player(tester).lives.count, lives - 1, reason: 'never twice');
    expect(find.byType(SigFailure), findsNothing);
  });

  // Phase 18 emulator QA: with one life the panel promised a retry the
  // player cannot have (a level needs a life to start, GDD §8).
  testWidgets('the last life says Retry leads to a wait', (tester) async {
    final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: testNowMs);
    await bootToGame(
      tester,
      saves: FakeSaveStore()
        ..primary = SaveCodec.encodeText(
          fresh.copyWith(lives: LivesState(count: 1, regenAnchorMs: testNowMs)),
        ),
    );
    await exhaust(tester);
    await pumpUntil(tester, find.byType(SigFailure));
    await pumpFrames(tester);
    expect(
      find.text('Retry uses your last life  ·  then wait for a refill'),
      findsOneWidget,
    );
    expect(find.textContaining('0 of 5 left'), findsNothing);
    await tester.tap(find.text('RETRY'));
    await pumpUntil(tester, find.text('OUT OF LIVES'));
    expect(player(tester).lives.count, 0);
  });

  testWidgets('the heart cracks only once the life is spent', (tester) async {
    await bootToGame(tester);
    final lives = player(tester).lives.count;
    await exhaust(tester);
    await pumpUntil(tester, find.byType(SigFailure));
    await pumpFrames(tester);
    await tester.tap(find.text('RETRY'));
    // Within the heart-loss beat: saved first, then the crack plays.
    await pumpFrames(tester, total: const Duration(milliseconds: 200));
    final row = tester.widget<SigLifeRow>(find.byType(SigLifeRow));
    expect(player(tester).lives.count, lives - 1);
    expect(row.lives, lives, reason: 'the count before the deduction');
    expect(row.crack, greaterThan(0));
  });

  for (final p in const [SignaturePalette.light, SignaturePalette.darkMode]) {
    final theme = p.dark ? 'dark' : 'light';
    testWidgets('failure panel with recovery fits ($theme)', (tester) async {
      tester.view.physicalSize = const Size(360 * 2, 740 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              backgroundColor: p.backgroundBottom,
              body: Align(
                alignment: Alignment.bottomCenter,
                child: SigFailure(
                  palette: p,
                  t: 1,
                  goals: const [],
                  lives: 4,
                  time: 0,
                  onRetry: () {},
                  recovery: [
                    SigRecovery(
                      label: 'UNDO',
                      art: ArtAssets.reward('booster_undo'),
                      badge: '×2',
                      onPressed: () {},
                    ),
                    SigRecovery(
                      label: 'FREE TURN',
                      art: ArtAssets.reward('booster_freeTurn'),
                      coins: 60,
                      onPressed: null,
                    ),
                    SigRecovery(label: '+5 MOVES', coins: 90, onPressed: () {}),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await decodeAll(tester, find.byType(SigFailure), [
        for (final name in const ['booster_undo', 'booster_freeTurn'])
          ResizeImage(AssetImage(ArtAssets.reward(name)), width: 128),
        ArtAssets.mascotImage(MascotPose.worried),
      ]);
      await pumpFrames(tester, total: const Duration(milliseconds: 600));
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('UNDO, ×2'), findsOneWidget);
      expect(
        find.bySemanticsLabel('FREE TURN, 60 coins, unavailable'),
        findsOneWidget,
      );
      await capturePng(tester, key, '05_failure/out_of_moves_$theme');
      expect(
        find.text('Retry uses 1 life  ·  3 of 5 left afterwards'),
        findsOneWidget,
      );
      expect(find.text('+5 MOVES'), findsOneWidget);
      expect(find.text('90'), findsOneWidget);
      expect(tester.widget<SigLifeRow>(find.byType(SigLifeRow)).lives, 4);
      if (out.isEmpty) return;
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final img = await boundary.toImage(pixelRatio: 2);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        img.dispose();
        final file = File('$out/failure_$theme.png')
          ..createSync(recursive: true);
        await file.writeAsBytes(png!.buffer.asUint8List());
      });
    });
  }
}
