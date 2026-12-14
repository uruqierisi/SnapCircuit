// Dev-only (Phase 18.4): real levels on the board with the illustrated
// devices, Light and Dark, small and large boards. See
// island_preview_test.dart.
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
    for (final level in [6, 95, 1400]) {
      testWidgets('board dark=$dark level=$level', (tester) async {
        await tester.runAsync(loadArtRasters);
        await bootToMenu(
          tester,
          saves: seededSaves(level),
          storage: FakeSettingsStorage({
            'settings.theme_mode': dark ? 'dark' : 'light',
          }),
        );
        await tester.tap(find.textContaining('PLAY  ·  LEVEL'));
        await pumpFrames(tester, total: const Duration(seconds: 3));
        await _shoot(tester, 'board_${dark ? 'dark' : 'light'}_$level');
      });
    }
  }
}
