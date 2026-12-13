import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/core/constants/app_constants.dart';
import 'package:snap_circuit/features/menu/sig_studio_intro.dart';

double _opacity(WidgetTester tester) =>
    tester.widget<Opacity>(find.byType(Opacity)).opacity;

Future<void> _pump(WidgetTester tester, double k, {bool still = false}) =>
    tester.pumpWidget(
      MaterialApp(
        home: SigStudioIntro(progress: k, still: still),
      ),
    );

void main() {
  testWidgets('shows the exact attribution and fades it in', (tester) async {
    await _pump(tester, 0);
    expect(find.text(AppConstants.attribution), findsOneWidget);
    expect(_opacity(tester), 0);
    await _pump(tester, 0.5);
    expect(_opacity(tester), 1);
  });

  testWidgets('reduced motion shows everything at once', (tester) async {
    await _pump(tester, 0, still: true);
    expect(_opacity(tester), 1);
  });

  test('sits on Midnight Navy, the native launch colour', () {
    expect(SigStudioIntro.palette, SignaturePalette.darkMode);
    expect(
      SigStudioIntro.palette.backgroundTop.toARGB32(),
      0xFF080F1E,
      reason: 'matches @color/snap_midnight_navy',
    );
  });
}
