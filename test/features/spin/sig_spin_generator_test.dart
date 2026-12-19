import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/rewards/scene_frame.dart';
import 'package:snap_circuit/features/spin/sig_spin_generator.dart';
import 'package:snap_circuit/features/spin/sig_spin_machine.dart';
import 'package:snap_circuit/features/spin/sig_spin_motion.dart';
import 'package:snap_circuit/features/spin/sig_spin_prize.dart';
import 'package:snap_circuit/game/economy/power_spin.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';

import '../../helpers/real_fonts.dart';
import '../../helpers/render_png.dart';

final GlobalKey _shot = GlobalKey();
const _wheel = PowerSpinConfig();

double _norm(double a) => (a % (2 * math.pi) + 2 * math.pi) % (2 * math.pi);

List<RewardLine> _coins(int n) => RewardDelta(coins: n).gains;

void main() {
  setUpAll(loadRealFonts);

  Future<({SigFeedbackLog log, List<int> closed})> open(
    WidgetTester tester, {
    int section = 2,
    List<RewardLine>? lines,
    bool still = false,
    int? lastSection,
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final log = SigFeedbackLog();
    final closed = <int>[];
    await tester.pumpWidget(
      RepaintBoundary(
        key: _shot,
        child: MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(size: size, disableAnimations: still),
            child: SigSpinGenerator(
              wheel: _wheel,
              canSpin: lastSection == null,
              lastSection: lastSection,
              coins: 1500,
              untilNext: () => const Duration(hours: 3),
              onSpin: () async =>
                  (section: section, lines: lines ?? _coins(40)),
              onClose: () => closed.add(1),
              feedback: log,
            ),
          ),
        ),
      ),
    );
    await decodeAll(tester, find.byType(SigSpinGenerator), [
      ...SigSpinMachine.images(_wheel),
      SceneBackdrop.image('spin_chamber'),
    ]);
    await tester.pump();
    return (log: log, closed: closed);
  }

  Future<void> frames(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 16) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  double angle(WidgetTester tester) =>
      tester.widget<SigSpinMachine>(find.byType(SigSpinMachine)).angle;

  Finder balance(int n) => find.bySemanticsLabel('$n coins');

  test('the run stays inside the owner targets', () {
    expect(
      SigSpinGenerator.spinTime.inMilliseconds,
      inInclusiveRange(3500, 5000),
    );
    expect(
      SigSpinGenerator.showTime.inMilliseconds,
      inInclusiveRange(4500, 5600),
    );
  });

  test('the timeline lands exactly and ticks once per spoke crossing', () {
    for (final section in const [0, 3, 7]) {
      final run = SpinRun(sections: 8, canSpin: true)..start(section);
      final cues = <SigSound>[];
      var last = run.angle;
      var maxStep = 0.0;
      for (var i = 0; i < 400; i++) {
        cues.addAll(run.advance(1 / 60));
        maxStep = math.max(maxStep, (run.angle - last).abs());
        last = run.angle;
      }
      expect(
        _norm(run.angle),
        closeTo(_norm(SigSpinMachine.restingAngle(section, 8)), 1e-9),
      );
      expect(maxStep, lessThan(2 * math.pi / 8), reason: 'no teleporting');
      final ticks = cues.where((c) => c == SigSound.wheelTick).length;
      expect(ticks, inInclusiveRange(40, 8 * (SpinRun.turns + 1)));
      expect(cues.where((c) => c == SigSound.wheelLand), hasLength(1));
      expect(cues.where((c) => c == SigSound.rewardReveal), hasLength(1));
      expect(run.phase, SpinPhase.revealed);
    }
  });

  test('Ohmi starts the generator, watches, then cheers', () {
    final run = SpinRun(sections: 8, canSpin: true)..start(2);
    expect(run.ohmiAct, OhmiAct.operate);
    for (var i = 0; i < 120; i++) {
      run.advance(1 / 60);
    }
    expect(run.ohmiAct, OhmiAct.watch);
    for (var i = 0; i < 300; i++) {
      run.advance(1 / 60);
    }
    expect(run.ohmiAct, OhmiAct.cheer);
  });

  testWidgets('the balance stays at its pre-spin value until collection', (
    tester,
  ) async {
    final r = await open(tester, section: 0);
    expect(balance(1500), findsOneWidget);
    await tester.tap(find.text('SPIN  ·  FREE TODAY'));
    await frames(tester, 2000);
    expect(balance(1500), findsOneWidget, reason: 'no spoiler mid-spin');
    await frames(tester, 3600);
    expect(find.text('+40 COINS'), findsOneWidget);
    expect(balance(1500), findsOneWidget, reason: 'still held at reveal');
    await tester.tap(find.text('COLLECT'));
    await frames(tester, 1800);
    expect(balance(1540), findsOneWidget);
    expect(r.closed, [1]);
    await tester.tap(find.text('COLLECT'), warnIfMissed: false);
    await frames(tester, 400);
    expect(r.closed, [1], reason: 'collect never runs twice');
  });

  testWidgets('a lives prize with full lives shows the coins it paid', (
    tester,
  ) async {
    await open(tester, section: 3);
    await tester.tap(find.text('SPIN  ·  FREE TODAY'));
    await frames(tester, 5800);
    expect(find.text('+40 COINS'), findsOneWidget);
    expect(find.text('Your lives are already full!'), findsOneWidget);
    expect(find.textContaining('FULL LIVES (OR'), findsNothing);
  });

  test('payout texts follow the saved delta', () {
    const lives = SpinLives(coinsIfFull: 40);
    expect(spinPaidNote(lives, _coins(40)), 'Your lives are already full!');
    expect(spinPaidNote(lives, RewardDelta(lives: 3).gains), 'Lives refilled!');
    expect(
      spinPaidText(RewardDelta(coins: 60, boosters: const {}).gains),
      '+60 COINS',
    );
  });

  testWidgets('skip shows the same saved prize at once', (tester) async {
    await open(tester, section: 5);
    await tester.tap(find.text('SPIN  ·  FREE TODAY'));
    await frames(tester, 900);
    await tester.tap(find.text('SKIP'));
    await frames(tester, 32);
    expect(
      _norm(angle(tester)),
      closeTo(_norm(SigSpinMachine.restingAngle(5, 8)), 1e-6),
    );
    expect(find.text('COLLECT'), findsOneWidget);
    expect(find.text('+40 COINS'), findsOneWidget);
  });

  testWidgets('reduced motion skips the run', (tester) async {
    final r = await open(tester, section: 1, still: true);
    await tester.tap(find.text('SPIN  ·  FREE TODAY'));
    await tester.pump();
    await tester.pump();
    expect(find.text('COLLECT'), findsOneWidget);
    expect(r.log.played.where((s) => s == SigSound.wheelTick), isEmpty);
  });

  testWidgets('used today offers no spin', (tester) async {
    await open(tester, lastSection: 4);
    expect(find.text('SPIN  ·  FREE TODAY'), findsNothing);
    expect(find.text('DONE'), findsOneWidget);
    expect(find.textContaining('Next free spin'), findsOneWidget);
  });

  for (final size in const [Size(320, 568), Size(360, 740), Size(412, 915)]) {
    testWidgets('fits ${size.width.toInt()}×${size.height.toInt()}', (
      tester,
    ) async {
      await open(
        tester,
        section: 7,
        size: size,
        lines: RewardDelta(coins: 60, boosters: const {}).gains,
      );
      await tester.tap(find.text('SPIN  ·  FREE TODAY'));
      await frames(tester, 5800);
      expect(tester.takeException(), isNull);
      final plate = tester.getRect(find.text('+60 COINS'));
      final button = tester.getRect(find.text('COLLECT'));
      expect(
        plate.bottom,
        lessThan(button.top),
        reason: 'plate above the buttons',
      );
    });
  }

  testWidgets('renders ready, turning, prize and collected', (tester) async {
    await open(tester, section: 0);
    await frames(tester, 300);
    await capturePng(tester, _shot, '08_spin/gen_ready');
    await tester.tap(find.text('SPIN  ·  FREE TODAY'));
    await frames(tester, 600);
    await capturePng(tester, _shot, '08_spin/gen_charge');
    await frames(tester, 1400);
    await capturePng(tester, _shot, '08_spin/gen_turning');
    await frames(tester, 3600);
    await capturePng(tester, _shot, '08_spin/gen_prize');
    expect(tester.takeException(), isNull);
  });
}
