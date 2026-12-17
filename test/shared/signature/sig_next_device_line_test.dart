import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/shared/signature/sig_next_device_line.dart';

import '../../helpers/real_fonts.dart';

void main() {
  setUpAll(loadRealFonts);

  Future<void> pumpLine(WidgetTester tester, String name, double width) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                child: SigNextDeviceLine(
                  name: name,
                  level: 120,
                  style: SigType.label.copyWith(fontSize: 10),
                ),
              ),
            ),
          ),
        ),
      );

  testWidgets('a name that fits keeps the full label', (tester) async {
    await pumpLine(tester, 'Fan', 236);
    expect(find.text('NEXT DEVICE · FAN'), findsOneWidget);
  });

  // Phase 18 emulator QA: the Home journey line is 236 dp wide on a
  // 360 dp phone (OPPO A72); 'ELECTRIC MO…' and 14 other names were cut.
  testWidgets('every device name is whole on a 360 dp phone', (tester) async {
    for (final d in DeviceModel.values) {
      await pumpLine(tester, d.label, 236);
      final name = tester.renderObject<RenderParagraph>(
        find.textContaining(d.label.toUpperCase()),
      );
      expect(name.didExceedMaxLines, isFalse, reason: d.label);
    }
  });

  testWidgets('a long device name shortens; the level never does', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 240,
              child: SigNextDeviceLine(
                name: 'Maintenance Mech Charging Station',
                level: 1500,
                style: TextStyle(fontSize: 12),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final level = find.text(' · LEVEL 1500');
    expect(level, findsOneWidget);
    final paragraph = tester.renderObject<RenderParagraph>(level);
    expect(paragraph.didExceedMaxLines, isFalse);
    final name = tester.renderObject<RenderParagraph>(
      find.textContaining('NEXT · MAINTENANCE'),
    );
    expect(name.didExceedMaxLines, isTrue, reason: 'the name gives way');
  });
}
