import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/store/sig_confirm_sheet.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

import '../helpers/pump_app.dart';

const _palettes = {
  'light': SignaturePalette.light,
  'dark': SignaturePalette.darkMode,
};

/// The phone sizes the confirmation is checked on: a small phone, the
/// owner's OPPO A72 (393 × 873 dp) and a large phone.
const _sizes = [Size(320, 640), Size(393, 873), Size(430, 932)];

Color _textColour(WidgetTester tester, String label) =>
    tester.widget<Text>(find.text(label)).style?.color ?? Colors.transparent;

Future<void> _pumpSheet(
  WidgetTester tester,
  SignaturePalette p,
  Size size, {
  VoidCallback? onConfirm,
  VoidCallback? onCancel,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        backgroundColor: p.scrim,
        body: Align(
          alignment: Alignment.bottomCenter,
          child: SigConfirmSheet(
            palette: p,
            title: '3 × Undo',
            detail: 'Adds 3 Undos to your boosters.',
            price: 40,
            balance: 200,
            onConfirm: onConfirm ?? () {},
            onCancel: onCancel ?? () {},
          ),
        ),
      ),
    ),
  );
  await pumpFrames(tester, total: const Duration(milliseconds: 300));
}

void main() {
  group('button labels never disappear into their fill', () {
    for (final MapEntry(key: name, value: p) in _palettes.entries) {
      test('$name: every palette colour gets a readable label', () {
        final fills = [
          p.accent,
          p.success,
          p.warning,
          p.danger,
          p.lockedBody,
          p.surface,
          p.surfaceHigh,
          p.gold,
          ...p.materials,
        ];
        for (final fill in fills) {
          expect(
            SigButton.contrast(SigButton.labelOn(fill, p), fill),
            greaterThanOrEqualTo(SigButton.minLabelContrast),
            reason: 'fill $fill',
          );
        }
      });

      test('$name: the secondary button reads on the sheet surface', () {
        // Label: AA normal text. Outline: AA for interface parts (3:1).
        expect(SigButton.contrast(p.text, p.surface), greaterThan(4.5));
        expect(SigButton.contrast(p.textMuted, p.surface), greaterThan(3));
        expect(SigButton.contrast(p.text, p.surfaceHigh), greaterThan(4.5));
      });
    }
  });

  for (final MapEntry(key: name, value: p) in _palettes.entries) {
    for (final size in _sizes) {
      testWidgets(
        '$name ${size.width.toInt()}×${size.height.toInt()}: the purchase '
        'sheet states everything and both actions are readable',
        (tester) async {
          await _pumpSheet(tester, p, size);
          expect(tester.takeException(), isNull, reason: 'no overflow');
          expect(find.text('3 × UNDO'), findsOneWidget);
          expect(find.text('Adds 3 Undos to your boosters.'), findsOneWidget);
          expect(find.bySemanticsLabel('PRICE 40 coins'), findsOneWidget);
          expect(
            find.bySemanticsLabel('YOUR BALANCE 200 coins'),
            findsOneWidget,
          );
          expect(
            find.bySemanticsLabel('BALANCE AFTER 160 coins'),
            findsOneWidget,
          );
          // Cancel is drawn in the text colour on the sheet's surface.
          expect(
            SigButton.contrast(_textColour(tester, 'CANCEL'), p.surface),
            greaterThan(4.5),
          );
          expect(
            SigButton.contrast(_textColour(tester, 'BUY FOR 40'), p.success),
            greaterThanOrEqualTo(SigButton.minLabelContrast),
          );
          // Both buttons are full-width, tappable targets.
          final cancel = tester.getSize(find.bySemanticsLabel('CANCEL'));
          expect(cancel.height, greaterThanOrEqualTo(48));
          expect(cancel.width, greaterThan(size.width * 0.8));
        },
      );
    }
  }

  testWidgets('only the first decision counts', (tester) async {
    var confirms = 0;
    var cancels = 0;
    await _pumpSheet(
      tester,
      SignaturePalette.light,
      const Size(393, 873),
      onConfirm: () => confirms++,
      onCancel: () => cancels++,
    );
    await tester.tap(find.text('BUY FOR 40'));
    await tester.tap(find.text('BUY FOR 40'), warnIfMissed: false);
    await tester.tap(find.text('CANCEL'), warnIfMissed: false);
    await pumpFrames(tester, total: const Duration(milliseconds: 200));
    expect(confirms, 1);
    expect(cancels, 0);
  });

  testWidgets('cancel alone calls cancel once', (tester) async {
    var confirms = 0;
    var cancels = 0;
    await _pumpSheet(
      tester,
      SignaturePalette.darkMode,
      const Size(393, 873),
      onConfirm: () => confirms++,
      onCancel: () => cancels++,
    );
    await tester.tap(find.text('CANCEL'));
    await tester.tap(find.text('CANCEL'), warnIfMissed: false);
    await pumpFrames(tester, total: const Duration(milliseconds: 200));
    expect((confirms, cancels), (0, 1));
  });
}
