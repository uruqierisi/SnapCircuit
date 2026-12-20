import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/store/sig_confirm_sheet.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

import '../../helpers/real_fonts.dart';

/// Phase 18D: the confirm sheet opened through its real modal route. The
/// default modal caps a sheet at 9/16 of the screen, which cut the
/// short-of-coins OK button off behind the gesture bar on a 412×923
/// emulator; these cases open it the way the store does.
void main() {
  setUpAll(loadRealFonts);

  const sizes = [
    Size(320, 568),
    Size(360, 740),
    Size(390, 844),
    Size(412, 923),
  ];
  const gestureBar = 24.0;

  /// The sheet's stage animates continuously, so it never settles.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(
    WidgetTester tester,
    SignaturePalette p,
    Size size,
    double scale, {
    required int balance,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(
      top: 40 * 3,
      bottom: gestureBar * 3,
    );
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child ?? const SizedBox.shrink(),
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => SigConfirmSheet.show(
                  context,
                  palette: p,
                  sheet: (sheet) => SigConfirmSheet(
                    palette: p,
                    title: '3 × Undo',
                    detail: 'Adds 3 Undos to your boosters.',
                    price: 40,
                    balance: balance,
                    art: const SizedBox.square(dimension: 84),
                    onConfirm: () => Navigator.of(sheet).pop(true),
                    onCancel: () => Navigator.of(sheet).pop(false),
                    onEarn: () => Navigator.of(sheet).pop(false),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  Finder action(String label) =>
      find.ancestor(of: find.text(label), matching: find.byType(SigButton));

  void expectAboveGestureBar(WidgetTester tester, Finder button, Size size) {
    final rect = tester.getRect(button);
    expect(
      rect.bottom,
      lessThanOrEqualTo(size.height - gestureBar),
      reason: 'button bottom ${rect.bottom} on ${size.width}×${size.height}',
    );
  }

  for (final p in const [SignaturePalette.light, SignaturePalette.darkMode]) {
    final theme = p.dark ? 'dark' : 'light';
    for (final size in sizes) {
      for (final scale in const [1.0, 1.3]) {
        final tag = '${size.width.toInt()}×${size.height.toInt()} $scale';

        testWidgets('short of coins: OK fully visible ($theme, $tag)', (
          tester,
        ) async {
          await open(tester, p, size, scale, balance: 20);
          final ok = action('OK');
          await tester.ensureVisible(ok);
          await settle(tester);
          expectAboveGestureBar(tester, ok, size);
          await tester.tap(ok);
          await settle(tester);
          expect(find.text('NOT ENOUGH COINS'), findsNothing);
          expect(tester.takeException(), isNull);
        });

        testWidgets('confirm: CANCEL fully visible ($theme, $tag)', (
          tester,
        ) async {
          await open(tester, p, size, scale, balance: 200);
          final cancel = action('CANCEL');
          await tester.ensureVisible(cancel);
          await settle(tester);
          expectAboveGestureBar(tester, cancel, size);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('roomy phones show every action without scrolling', (
    tester,
  ) async {
    const size = Size(412, 923);
    await open(tester, SignaturePalette.light, size, 1.0, balance: 20);
    expectAboveGestureBar(tester, action('OK'), size);
  });
}
