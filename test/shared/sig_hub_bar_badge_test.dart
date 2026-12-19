import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/shared/signature/sig_hub_bar.dart';

import '../helpers/real_fonts.dart';

/// Phase 18C §11: the NEW badge never covers the tab's icon.
void main() {
  setUpAll(loadRealFonts);

  test('the badge shows a compact count', () {
    expect(SigHubBar.compact('11 NEW'), '11');
    expect(SigHubBar.compact('140 NEW'), '99+');
    expect(SigHubBar.compact('NEW'), 'NEW');
  });

  for (final width in const [320.0, 360.0, 412.0]) {
    testWidgets('11 NEW stays clear of the Devices icon at ${width.toInt()}', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width * 3, 200 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      const p = SignaturePalette.light;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: SigHubBar(
              palette: p,
              items: SigHomeScreen.items(p, newDevices: 11),
              selected: 1,
              onSelect: (_) {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('DEVICES tab, 11 NEW'), findsOneWidget);
      final badge = tester.getRect(find.text('11'));
      final label = tester.getRect(find.text('DEVICES'));
      // The icon sits centred over the label, 32 wide (scaled down only
      // under large text).
      final icon = Rect.fromCenter(
        center: Offset(label.center.dx, label.top - 18),
        width: 32,
        height: 32,
      );
      expect(badge.overlaps(icon.deflate(2)), isFalse);
    });
  }
}
