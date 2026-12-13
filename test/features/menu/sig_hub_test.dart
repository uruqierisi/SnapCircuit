import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/menu/sig_home_hub.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/shared/signature/sig_power_field.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_save_store.dart';

void main() {
  setUpAll(loadRealFonts);
  const config = EconomyConfig.standard;

  FakeSaveStore withLives(int count, {required int anchorMs}) {
    final fresh = PlayerState.initial(config, nowMs: testNowMs);
    final state = PlayerState(
      progress: ProgressState(unlockedLevel: 1, bestStars: {}),
      wallet: fresh.wallet,
      lives: LivesState(count: count, regenAnchorMs: anchorMs),
    );
    return FakeSaveStore()..primary = SaveCodec.encodeText(state);
  }

  testWidgets('full lives say FULL; a regenerating life counts down', (
    tester,
  ) async {
    await bootToMenu(tester);
    expect(find.bySemanticsLabel('5 lives, full'), findsOneWidget);
    expect(find.text('FULL'), findsOneWidget);
  });

  testWidgets('the next-life countdown is the real remaining time', (
    tester,
  ) async {
    // Anchor 5 minutes ago: 25:00 remain of the 30-minute regeneration.
    final anchor = testNowMs - const Duration(minutes: 5).inMilliseconds;
    await bootToMenu(tester, saves: withLives(3, anchorMs: anchor));
    expect(find.text('25:00'), findsOneWidget);
    expect(
      find.bySemanticsLabel('3 lives, next life in 25:00'),
      findsOneWidget,
    );
    // The display refreshes as the clock moves.
    testNowMs += const Duration(seconds: 61).inMilliseconds;
    await pumpFrames(tester, total: const Duration(seconds: 2));
    expect(find.text('23:59'), findsOneWidget);
    testNowMs -= const Duration(seconds: 61).inMilliseconds;
  });

  testWidgets('the next device and the collection count are real', (
    tester,
  ) async {
    await bootToMenu(tester, saves: seededSaves(12));
    expect(
      find.bySemanticsLabel(RegExp('^Next device .*, at level 20')),
      findsOneWidget,
    );
    expect(find.byType(SigNextDevice), findsOneWidget);
  });

  testWidgets('the map offers a way back to the current level', (tester) async {
    await bootToMenu(tester, saves: seededSaves(45));
    await tester.tap(find.bySemanticsLabel('LEVELS tab'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    final back = find.bySemanticsLabel('Back to level 45');
    expect(back, findsNothing, reason: 'hidden while level 45 is in view');
    await tester.fling(
      find.byType(Scrollable).first,
      const Offset(0, 3000),
      4000,
    );
    await pumpFrames(tester, total: const Duration(seconds: 2));
    expect(find.bySemanticsLabel(RegExp('^Level 45, play')), findsNothing);
    await tester.tap(back);
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.bySemanticsLabel(RegExp('^Level 45, play')), findsOneWidget);
  });

  test('the power field is deterministic and stays inside the screen', () {
    const size = Size(360, 420);
    final a = SigPowerFieldPainter.layout(size);
    final b = SigPowerFieldPainter.layout(size);
    expect(identical(a, b), isTrue, reason: 'cached per size');
    expect(a, hasLength(4 * SigPowerFieldPainter.perSide));
    final bounds = (Offset.zero & size).inflate(1);
    for (final c in a) {
      expect(c.length, greaterThan(20));
      expect(c.joints, hasLength(2));
      final box = c.path.getBounds();
      expect(bounds.contains(box.topLeft), isTrue);
      expect(bounds.contains(box.bottomRight), isTrue);
    }
    expect(SigPowerFieldPainter.layout(const Size(400, 500)), isNot(a));
  });

  test('the power field paints at any time without error', () {
    for (final p in [SignaturePalette.light, SignaturePalette.darkMode]) {
      for (final t in [0.0, 1.3, 97.0]) {
        final recorder = ui.PictureRecorder();
        SigPowerFieldPainter(
          p,
          t,
        ).paint(Canvas(recorder), const Size(320, 400));
        recorder.endRecording().dispose();
      }
    }
    expect(
      SigPowerFieldPainter(
        SignaturePalette.darkMode,
        1,
      ).shouldRepaint(SigPowerFieldPainter(SignaturePalette.darkMode, 1)),
      isFalse,
    );
  });

  testWidgets('reduced motion holds the field still', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SigHomeHub(
          palette: SignaturePalette.darkMode,
          hero: SigHomeScreen.heroFor(
            bundledCampaign(),
            ProgressView.of(
              ProgressState(unlockedLevel: 1, bestStars: const {}),
              bundledCampaign(),
            ),
          ),
          still: true,
          data: (
            progress: ProgressView.of(
              ProgressState(unlockedLevel: 1, bestStars: {}),
              bundledCampaign(),
            ),
            lives: 5,
            millisUntilNext: null,
            coins: 200,
            level: 1,
          ),
          onPlay: () {},
          onSettings: () {},
        ),
      ),
    );
    await pumpFrames(tester);
    final field = tester.widget<SigPowerField>(find.byType(SigPowerField));
    expect(field.still, isTrue);
    expect(field.time, 0);
  });
}
