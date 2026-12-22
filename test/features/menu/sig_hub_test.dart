import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/lab_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/journey/sig_journey_entry.dart';
import 'package:snap_circuit/features/menu/island/island_effects.dart';
import 'package:snap_circuit/features/menu/island/sig_island_scene.dart';
import 'package:snap_circuit/features/menu/lab/lab_backdrop.dart';
import 'package:snap_circuit/features/menu/lab/lab_layout.dart';
import 'package:snap_circuit/features/menu/lab/sig_lab_scene.dart';
import 'package:snap_circuit/features/menu/sig_home_hub.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/progression/overcharge_state.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_overcharge_meter.dart';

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
    // Anchor 1 minute ago: 02:00 remain of the 3-minute regeneration.
    final anchor = testNowMs - const Duration(minutes: 1).inMilliseconds;
    await bootToMenu(tester, saves: withLives(3, anchorMs: anchor));
    expect(find.text('02:00'), findsOneWidget);
    expect(
      find.bySemanticsLabel('3 lives, next life in 02:00'),
      findsOneWidget,
    );
    // The display refreshes as the clock moves.
    testNowMs += const Duration(seconds: 61).inMilliseconds;
    await pumpFrames(tester, total: const Duration(seconds: 2));
    expect(find.text('00:59'), findsOneWidget);
    testNowMs -= const Duration(seconds: 61).inMilliseconds;
  });

  testWidgets('the next device and the collection count are real', (
    tester,
  ) async {
    await bootToMenu(
      tester,
      saves: seededSaves(
        12,
        bestStars: {
          for (var l = 1; l <= 11; l++) 'c${'$l'.padLeft(3, '0')}': 3,
        },
      ),
    );
    // The Journey Rewards card carries the next device (Phase 17).
    expect(
      find.bySemanticsLabel(
        RegExp(r'^Journey rewards\. .*Next device Mini Robot at level 20\.'),
      ),
      findsOneWidget,
    );
    expect(find.byType(SigJourneyEntry), findsOneWidget);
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

  test('the lab grows with the campaign', () {
    ProgressView view(int unlocked, {bool all = false}) => ProgressView(
      levels: 100,
      unlockedLevel: unlocked,
      stars: [for (var n = 1; n <= 100; n++) all || n < unlocked ? 1 : 0],
    );
    final start = LabProgress.of(view(1));
    expect(start.charge, 0);
    expect(start.rings, 1);
    expect(start.collected.where((c) => c), isEmpty);
    expect(start, LabProgress.empty);
    final mid = LabProgress.of(view(46));
    expect(mid.sectorsDone, 4);
    expect(mid.rings, 2);
    expect(mid.collected.where((c) => c), hasLength(4));
    expect(mid.cityLight, greaterThan(start.cityLight));
    final done = LabProgress.of(view(100, all: true));
    expect(done.complete, isTrue);
    expect(done.rings, 4);
    expect(done.collected.every((c) => c), isTrue);
  });

  test('the lab paints in both themes at any time and size', () {
    for (final p in [SignaturePalette.light, SignaturePalette.darkMode]) {
      final lab = LabPalette.of(dark: p.dark);
      for (final size in const [Size(320, 560), Size(393, 780)]) {
        for (final t in [0.0, 1.3, 97.0]) {
          final time = ValueNotifier(t);
          final recorder = ui.PictureRecorder();
          final canvas = Canvas(recorder);
          LabBackdropPainter(
            lab: lab,
            sig: p,
            progress: LabProgress.empty,
          ).paint(canvas, size);
          LabLivePainter(
            lab: lab,
            progress: LabProgress.empty,
            sectorLit: 3,
            time: time,
          ).paint(canvas, size);
          recorder.endRecording().dispose();
          time.dispose();
        }
      }
    }
  });

  test('the layout keeps the lab inside the canvas', () {
    for (final size in const [Size(320, 560), Size(393, 780), Size(600, 900)]) {
      final l = LabLayout(size);
      final bounds = Offset.zero & size;
      expect(bounds.contains(l.reactorBase), isTrue);
      expect(l.reactorBase.dy - l.reactorHeight, greaterThan(0));
      for (var i = 0; i < 10; i++) {
        expect(bounds.contains(l.slot(i)), isTrue, reason: 'slot $i');
      }
      expect(l.roverLeft, lessThan(l.roverRight));
    }
  });

  testWidgets('reduced motion holds the island still', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SigHomeHub(
          palette: SignaturePalette.darkMode,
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
    final scene = tester.widget<SigIslandScene>(find.byType(SigIslandScene));
    expect(scene.still, isTrue);
    expect(find.byType(SigMascot), findsOneWidget);
    final live = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.foregroundPainter)
        .whereType<IslandEffectsPainter>()
        .single;
    final before = live.time.value;
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(live.time.value, before);
    expect(find.text('Created by elevateurbox.com'), findsNothing);
  });

  for (final size in const [Size(320, 568), Size(393, 851)]) {
    testWidgets('Home shows the OVERCHARGE stage once there was a streak '
        '(not on short phones), without overflow at ${size.width.toInt()} dp', (
      tester,
    ) async {
      tester.view
        ..physicalSize = size * 3
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      Widget hub(OverchargeState s) => MaterialApp(
        home: SigHomeHub(
          palette: SignaturePalette.darkMode,
          still: true,
          streak: s,
          data: (
            progress: ProgressView.of(
              ProgressState(unlockedLevel: 4, bestStars: {}),
              bundledCampaign(),
            ),
            lives: 5,
            millisUntilNext: null,
            coins: 200,
            level: 4,
          ),
          onPlay: () {},
          onSettings: () {},
          journey: const SizedBox(height: 120),
        ),
      );
      await tester.pumpWidget(hub(OverchargeState.empty));
      await pumpFrames(tester);
      expect(find.byType(SigOverchargeMeter), findsNothing);
      await tester.pumpWidget(hub(const OverchargeState(streak: 3, best: 3)));
      await pumpFrames(tester);
      // Short phones keep the meter for the victory only.
      final shown = size.height >= SigHomeHub.shortHeight;
      expect(
        find.text('OVERCHARGE · ENERGIZED'),
        shown ? findsOneWidget : findsNothing,
      );
      expect(tester.takeException(), isNull);
      // A lost streak keeps the meter (empty) as the next short goal.
      await tester.pumpWidget(hub(const OverchargeState(best: 3)));
      await pumpFrames(tester);
      expect(find.text('OVERCHARGE'), shown ? findsOneWidget : findsNothing);
    });
  }
}
