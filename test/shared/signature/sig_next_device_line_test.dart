import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/shared/signature/sig_next_device_line.dart';

void main() {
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
      find.textContaining('NEXT DEVICE · MAINTENANCE'),
    );
    expect(name.didExceedMaxLines, isTrue, reason: 'the name gives way');
  });
}
