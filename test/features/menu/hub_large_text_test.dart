import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';

void main() {
  setUpAll(loadRealFonts);

  for (final scale in [1.3, 1.6]) {
    testWidgets('Home and its tab bar fit 320×640 at text scale $scale', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await bootToMenu(
        tester,
        size: const Size(320, 640),
        saves: seededSaves(30),
      );
      for (final tab in ['LEVELS', 'DEVICES', 'STORE', 'HOME']) {
        await tester.tap(find.bySemanticsLabel(RegExp('^$tab tab')));
        await pumpFrames(tester, total: const Duration(seconds: 1));
      }
      expect(find.textContaining('PLAY  ·  LEVEL'), findsOneWidget);
    });
  }
}
