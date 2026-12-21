import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_life_row.dart';

void main() {
  test('a losing heart contracts first, then breaks (Phase 18F §17)', () {
    expect(SigIcons.heartSqueeze(0), 1);
    expect(SigIcons.heartBreak(0.1), 0);
    expect(SigIcons.heartSqueeze(SigIcons.heartContract), closeTo(0.86, 1e-9));
    expect(SigIcons.heartBreak(SigIcons.heartContract), 0);
    expect(SigIcons.heartBreak(0.6), greaterThan(0));
    expect(SigIcons.heartBreak(1), 1);
    expect(SigIcons.heartSqueeze(1), closeTo(1, 1e-9));
    var last = 0.0;
    for (var t = 0.0; t <= 1; t += 0.05) {
      final k = SigIcons.heartBreak(t);
      expect(k, greaterThanOrEqualTo(last));
      last = k;
    }
  });

  test('the heart paints at every step in both themes', () {
    for (final p in [SignaturePalette.light, SignaturePalette.darkMode]) {
      for (var t = 0.0; t <= 1; t += 0.05) {
        final recorder = ui.PictureRecorder();
        SigIcons.heart(Canvas(recorder), p, crack: t);
        recorder.endRecording().dispose();
      }
    }
  });

  testWidgets('remaining hearts settle while the spent one breaks', (
    tester,
  ) async {
    Widget row(double crack) => MaterialApp(
      home: Center(
        child: SigLifeRow(
          palette: SignaturePalette.darkMode,
          lives: 3,
          maxLives: 5,
          crack: crack,
        ),
      ),
    );
    await tester.pumpWidget(row(0));
    expect(find.byType(Transform), findsNothing);
    await tester.pumpWidget(row(0.75));
    // Two settling hearts plus the spent one sinking.
    expect(find.byType(Transform), findsNWidgets(3));
    expect(
      find.bySemanticsLabel('A life was used, 2 of 5 left'),
      findsOneWidget,
    );
  });

  testWidgets('reduced motion: no shake or bounce, the spent heart fades', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SigLifeRow(
            palette: SignaturePalette.darkMode,
            lives: 3,
            maxLives: 5,
            crack: 0.75,
            still: true,
          ),
        ),
      ),
    );
    expect(find.byType(Transform), findsNothing);
    final fade = tester.widget<Opacity>(find.byType(Opacity));
    expect(fade.opacity, lessThan(1));
  });
}
