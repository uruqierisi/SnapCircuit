// Dev-only (Phase 18 accessibility): Home on the smallest supported
// screen with large text, Light and Dark. See island_preview_test.dart.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';

import '../test/helpers/fake_settings_storage.dart';
import '../test/helpers/pump_app.dart';
import '../test/helpers/real_fonts.dart';
import '../test/helpers/sig_app.dart';

Future<void> _shoot(WidgetTester tester, String name) async {
  final view = tester.binding.renderViews.first;
  final layer = view.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final physical = view.size * view.flutterView.devicePixelRatio;
    final image = await layer.toImage(Offset.zero & physical);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('test_preview/goldens/$name.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(loadRealFonts);
  for (final dark in [false, true]) {
    testWidgets('small large-text home dark=$dark', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.runAsync(loadArtRasters);
      await bootToMenu(
        tester,
        size: const Size(320, 640),
        saves: seededSaves(30),
        storage: FakeSettingsStorage({
          'settings.theme_mode': dark ? 'dark' : 'light',
        }),
      );
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)),
        );
        await pumpFrames(tester, total: const Duration(milliseconds: 200));
      }
      await _shoot(tester, 'a11y_home_${dark ? 'dark' : 'light'}');
      await tester.tap(find.bySemanticsLabel(RegExp('^LEVELS tab')));
      await pumpFrames(tester, total: const Duration(seconds: 1));
      await _shoot(tester, 'a11y_map_${dark ? 'dark' : 'light'}');
    });
  }
}
