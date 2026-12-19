import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/spin/sig_spin_machine.dart';
import 'package:snap_circuit/features/spin/sig_spin_sheet.dart';
import 'package:snap_circuit/game/economy/power_spin.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

import '../../helpers/real_fonts.dart';
import '../../helpers/render_png.dart';

final GlobalKey _shot = GlobalKey();
const _wheel = PowerSpinConfig();

double _norm(double a) => (a % (2 * math.pi) + 2 * math.pi) % (2 * math.pi);

void main() {
  setUpAll(loadRealFonts);

  Future<SigFeedbackLog> open(
    WidgetTester tester, {
    int section = 2,
    bool still = false,
    SignaturePalette palette = SignaturePalette.light,
    int? lastSection,
  }) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final log = SigFeedbackLog();
    await tester.pumpWidget(
      RepaintBoundary(
        key: _shot,
        child: MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(390, 844),
              disableAnimations: still,
            ),
            child: Scaffold(
              backgroundColor: palette.backgroundTop,
              body: Align(
                alignment: Alignment.bottomCenter,
                child: SigSpinSheet(
                  palette: palette,
                  wheel: _wheel,
                  canSpin: lastSection == null,
                  lastSection: lastSection,
                  untilNext: () => const Duration(hours: 3),
                  onSpin: () async => (
                    section: section,
                    lines: <RewardLine>[RewardDelta(coins: 40).gains.first],
                  ),
                  onClose: () {},
                  feedback: log,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await decodeAll(
      tester,
      find.byType(SigSpinSheet),
      SigSpinMachine.images(_wheel),
    );
    await tester.pump();
    return log;
  }

  Future<void> frames(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 16) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  double angle(WidgetTester tester) =>
      tester.widget<SigSpinMachine>(find.byType(SigSpinMachine)).angle;

  test('the run stays inside the owner target of 3.5–5 s', () {
    final ms = SigSpinSheet.spinTime.inMilliseconds;
    expect(ms, inInclusiveRange(3500, 5000));
  });

  for (final section in const [0, 3, 7]) {
    testWidgets('lands exactly on saved section $section', (tester) async {
      final log = await open(tester, section: section);
      await tester.tap(find.text('SPIN  ·  FREE TODAY'));
      await frames(tester, 400);
      expect(find.text('SKIP'), findsOneWidget);
      expect(log.played.first, SigSound.wheelCharge);
      await frames(tester, SigSpinSheet.spinTime.inMilliseconds + 200);
      final rest = SigSpinMachine.restingAngle(section, 8);
      expect(_norm(angle(tester)), closeTo(_norm(rest), 1e-6));
      final ticks = log.played.where((s) => s == SigSound.wheelTick).length;
      // About six turns of eight spokes; frame-skipped spokes still tick
      // once per frame, never twice.
      expect(ticks, inInclusiveRange(30, 8 * (SigSpinSheet.turns + 1)));
      expect(log.played.last, isNot(SigSound.wheelTick));
      expect(log.played, contains(SigSound.wheelLand));
      expect(find.textContaining('YOU WON'), findsOneWidget);
      await frames(tester, 800);
      expect(find.text('+40'), findsOneWidget, reason: 'the prize lifts out');
    });
  }

  testWidgets('skip lands at once on the same section', (tester) async {
    await open(tester, section: 5);
    await tester.tap(find.text('SPIN  ·  FREE TODAY'));
    await frames(tester, 900);
    await tester.tap(find.text('SKIP'));
    await tester.pump();
    expect(
      _norm(angle(tester)),
      closeTo(_norm(SigSpinMachine.restingAngle(5, 8)), 1e-6),
    );
    expect(find.text('DONE'), findsOneWidget);
  });

  testWidgets('reduced motion skips the run', (tester) async {
    final log = await open(tester, section: 1, still: true);
    await tester.tap(find.text('SPIN  ·  FREE TODAY'));
    await tester.pump();
    await tester.pump();
    expect(find.text('DONE'), findsOneWidget);
    expect(log.played.where((s) => s == SigSound.wheelTick), isEmpty);
  });

  for (final p in const [SignaturePalette.light, SignaturePalette.darkMode]) {
    final theme = p.dark ? 'dark' : 'light';
    testWidgets('renders ready, spinning and landed ($theme)', (tester) async {
      await open(tester, palette: p, section: 0);
      await frames(tester, 200);
      expect(tester.takeException(), isNull);
      await capturePng(tester, _shot, '08_spin/spin_ready_$theme');
      await tester.tap(find.text('SPIN  ·  FREE TODAY'));
      await frames(tester, 1400);
      await capturePng(tester, _shot, '08_spin/spin_turning_$theme');
      await frames(tester, 3600);
      await capturePng(tester, _shot, '08_spin/spin_landed_$theme');
      expect(tester.takeException(), isNull);
    });
  }
}
