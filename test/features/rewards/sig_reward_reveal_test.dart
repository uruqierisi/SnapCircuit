import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/rewards/reward_art.dart';
import 'package:snap_circuit/features/rewards/sig_reward_reveal.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

import '../../helpers/real_fonts.dart';
import '../../helpers/render_png.dart';

final GlobalKey _shot = GlobalKey();

void main() {
  setUpAll(loadRealFonts);

  Future<void> frames(WidgetTester tester, Duration total) async {
    const step = Duration(milliseconds: 50);
    for (var t = Duration.zero; t < total; t += step) {
      await tester.pump(step);
    }
  }

  Future<void> open(
    WidgetTester tester,
    RewardDelta delta, {
    double width = 390,
    SigFeedbackLog? feedback,
    SignaturePalette palette = SignaturePalette.light,
  }) async {
    tester.view.physicalSize = Size(width * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: _shot,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => showRewardReveal(
                    context,
                    delta: delta,
                    title: 'CRATE OPENED',
                    intensity: RewardIntensity.major,
                    feedback: feedback ?? SigFeedbackLog(),
                    palette: palette,
                  ),
                  child: const Text('go'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await decodeAll(tester, find.text('go'), [
      for (final l in delta.gains) RewardArt.image(l),
    ]);
    await tester.tap(find.text('go'));
    await tester.pump();
  }

  testWidgets('shows the exact saved quantities and collects', (tester) async {
    final sounds = SigFeedbackLog();
    await open(
      tester,
      RewardDelta(coins: 120, boosters: {BoosterType.hammer: 1}),
      feedback: sounds,
    );
    await frames(tester, const Duration(seconds: 2));
    expect(find.text('+120'), findsOneWidget);
    expect(find.text('×1'), findsOneWidget);
    expect(find.text('HAMMER'), findsOneWidget);
    expect(
      sounds.played.where((s) => s == SigSound.rewardReveal),
      hasLength(2),
    );
    await tester.tap(find.text('COLLECT'));
    await frames(tester, const Duration(seconds: 1));
    expect(find.byType(SigRewardReveal), findsNothing);
    expect(sounds.played, contains(SigSound.collect));
  });

  testWidgets('a tap skips to the settled reveal, a second tap collects', (
    tester,
  ) async {
    await open(tester, RewardDelta(coins: 40));
    await frames(tester, const Duration(milliseconds: 500));
    await tester.tapAt(const Offset(20, 200));
    await tester.pump();
    expect(find.text('+40'), findsOneWidget);
    // An instant second tap belongs to the skip gesture.
    await tester.tapAt(const Offset(20, 200));
    await frames(tester, const Duration(milliseconds: 100));
    expect(find.byType(SigRewardReveal), findsOneWidget);
    await frames(tester, const Duration(milliseconds: 400));
    await tester.tapAt(const Offset(20, 200));
    await frames(tester, const Duration(seconds: 1));
    expect(find.byType(SigRewardReveal), findsNothing);
  });

  testWidgets('taps in the first moments do not skip the reveal', (
    tester,
  ) async {
    await open(tester, RewardDelta(coins: 40));
    await frames(tester, const Duration(milliseconds: 60));
    await tester.tapAt(const Offset(20, 200));
    await tester.pump();
    expect(find.text('+40'), findsNothing);
  });

  testWidgets('reduced motion: Back collects after the guard even when no '
      'frame was drawn meanwhile', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await open(tester, RewardDelta(coins: 40));
    await frames(tester, const Duration(milliseconds: 400));
    expect(find.text('+40'), findsOneWidget);
    // Nothing animates in reduced motion, so the screen draws no frames
    // while the player waits; time still passes.
    await tester.binding.delayed(const Duration(seconds: 1));
    await tester.binding.handlePopRoute();
    await frames(tester, const Duration(milliseconds: 300));
    expect(find.byType(SigRewardReveal), findsNothing);
  });

  for (final width in const [320.0, 412.0]) {
    for (final p in const [SignaturePalette.light, SignaturePalette.darkMode]) {
      testWidgets('six reward types fit at ${width.toInt()} dp '
          '(${p.dark ? 'dark' : 'light'})', (tester) async {
        await open(
          tester,
          RewardDelta(
            coins: 1860,
            lives: 2,
            boosters: {for (final t in BoosterType.values) t: 3},
          ),
          width: width,
          palette: p,
        );
        await frames(tester, const Duration(seconds: 3));
        expect(tester.takeException(), isNull);
        await capturePng(
          tester,
          _shot,
          '08_spin/reward_reveal_six_${width.toInt()}_${p.dark ? 'dark' : 'light'}',
        );
        final screen = Offset.zero & Size(width, 844);
        for (final label in ['COINS', 'LIVES', 'HAMMER', 'FREE TURN']) {
          final r = tester.getRect(find.text(label));
          expect(
            screen.contains(r.topLeft) && screen.contains(r.bottomRight),
            isTrue,
            reason: '$label at $r',
          );
        }
      });
    }
  }
}
