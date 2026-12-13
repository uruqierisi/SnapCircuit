import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/concept_palette.dart';
import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/design_lab/board/lab_board_painter.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/design_lab/concept.dart';
import 'package:snap_circuit/design_lab/design_lab_app.dart';
import 'package:snap_circuit/design_lab/lab_device_sheet.dart';
import 'package:snap_circuit/design_lab/lab_screen.dart';

import '../helpers/pump_app.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  LabScene start(int n) => LabScene.start(bundledCampaign().byNumber(n)!);

  group('LabScene uses the real engine', () {
    test('the stored solution solves every sampled level', () {
      for (final n in [1, 16, 20, 36, 50, 64, 100]) {
        final s = start(n).afterSolutionTaps(1 << 20);
        expect(s.solved, isTrue, reason: 'level $n');
        expect(s.movesLeft, greaterThanOrEqualTo(0), reason: 'level $n');
      }
    });

    test('leaving taps out keeps the level unsolved and counts moves', () {
      final s = start(20).afterSolutionTaps(-1);
      expect(s.solved, isFalse);
      expect(s.movesUsed, s.solutionTaps().length - 1);
    });

    test('locked tiles refuse a tap and cost nothing', () {
      final s = start(16);
      final locked = s.board.positions.firstWhere(
        (p) => s.board.tileAt(p).locked,
      );
      expect(identical(s.tap(locked), s), isTrue);
    });

    test('tutorial focus shows before the first move only', () {
      final s = start(1);
      expect(s.tutorialCell, isNotNull);
      expect(s.tutorialText, isNotNull);
      final moved = s.tap(s.tutorialCell!);
      expect(moved.tutorialCell, isNull);
      expect(moved.tutorialText, isNull);
    });

    test('multi-channel levels are detected', () {
      expect(start(1).multiChannel, isFalse);
      expect(start(64).multiChannel, isTrue);
    });
  });

  group('concept palettes', () {
    for (final c in ConceptId.values) {
      for (final dark in [false, true]) {
        final p = LabLook(c, dark: dark).palette;
        final mode = dark ? 'dark' : 'light';
        test('${c.code} $mode: idle conductor reads at 3:1 or more', () {
          final behind = c == ConceptId.industrial
              ? p.groove
              : p.tileBodies.first;
          expect(_contrast(p.conductorIdle, behind), greaterThanOrEqualTo(3));
        });
        if (c == ConceptId.modern) {
          test('c $mode: white conductor on every flooded channel ≥ 3:1', () {
            for (final ch in p.channels) {
              expect(_contrast(p.conductorHot, ch), greaterThanOrEqualTo(3));
            }
          });
        }
      }
    }

    test('channel colours wrap and body colours are deterministic', () {
      final p = const LabLook(ConceptId.industrial, dark: false).palette;
      expect(p.channel(p.channels.length), p.channel(0));
      expect(p.bodyAt(2, 3), p.bodyAt(2, 3));
      expect(p, isA<ConceptPalette>());
    });
  });

  group('compositions render', () {
    for (final c in ConceptId.values) {
      for (final dark in [false, true]) {
        testWidgets('${c.code} ${dark ? 'dark' : 'light'}: every state', (
          tester,
        ) async {
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 2.625;
          addTearDown(tester.view.reset);
          final look = LabLook(c, dark: dark);
          for (final (scene, overlay) in [
            (start(1), LabOverlay.none),
            (start(64).afterSolutionTaps(-1), LabOverlay.none),
            (start(20).afterSolutionTaps(1 << 20), LabOverlay.victory),
            (start(20), LabOverlay.failure),
            (start(20), LabOverlay.heartLoss),
          ]) {
            await tester.pumpWidget(
              MaterialApp(
                key: UniqueKey(),
                home: Scaffold(
                  body: LabScreen(
                    look: look,
                    scene: scene,
                    overlay: overlay,
                    armed: LabBooster.hint,
                  ),
                ),
              ),
            );
            await pumpFrames(tester, total: const Duration(milliseconds: 300));
            expect(tester.takeException(), isNull);
          }
          expect(find.textContaining('DESIGN PREVIEW'), findsOneWidget);
          await tester.pumpWidget(
            MaterialApp(home: LabDeviceSheet(look: look)),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.text('DEVICE SYSTEM'), findsOneWidget);
        });
      }
    }

    testWidgets('the booster preview is not interactive', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LabScreen(
              look: const LabLook(ConceptId.modern, dark: false),
              scene: start(20),
            ),
          ),
        ),
      );
      await pumpFrames(tester, total: const Duration(milliseconds: 200));
      expect(
        find.ancestor(
          of: find.text('Hammer'),
          matching: find.byType(IgnorePointer),
        ),
        findsWidgets,
      );
    });
  });

  testWidgets('the lab app plays a real move and shows the result', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(DesignLabApp(campaign: bundledCampaign()));
    await pumpFrames(tester, total: const Duration(milliseconds: 300));
    expect(find.text('7'), findsOneWidget);
    // Level 1's tutorial tile, located with the production BoardLayout.
    final scene = start(1);
    final cell = scene.tutorialCell!;
    final rect = tester.getRect(find.byWidgetPredicate((w) => w is GameWidget));
    final painter = LabBoardPainter(
      scene,
      const LabLook(ConceptId.industrial, dark: false),
    );
    final layout = painter.layoutFor(rect.size);
    final at =
        rect.topLeft +
        layout.tileRect(cell).center +
        Offset(0, painter.centreOffset(rect.size, layout));
    await tester.tapAt(at);
    await pumpFrames(tester, total: const Duration(milliseconds: 400));
    expect(find.text('6'), findsOneWidget);
    await tester.tap(find.byTooltip('Design lab controls'));
    await pumpFrames(tester, total: const Duration(milliseconds: 400));
    await tester.tap(find.text('Device system sheet'));
    await pumpFrames(tester, total: const Duration(milliseconds: 300));
    expect(find.text('DEVICE SYSTEM'), findsOneWidget);
  });
}
