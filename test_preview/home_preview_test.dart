// Dev-only (Phase 18): the real Home (hub + island) booted from a seeded
// save, Light and Dark, for layout review. See island_preview_test.dart.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/device_rasters.dart';

import '../test/helpers/fake_settings_storage.dart';
import '../test/helpers/pump_app.dart';
import '../test/helpers/real_fonts.dart';
import '../test/helpers/sig_app.dart';

const _size = Size(412, 915);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await pumpFrames(tester, total: const Duration(milliseconds: 200));
  }
}

Future<void> _shoot(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byType(RepaintBoundary).first,
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('test_preview/goldens/$name.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(loadRealFonts);
  for (final dark in [false, true]) {
    for (final level in [1, 140]) {
      testWidgets('home dark=$dark level=$level', (tester) async {
        await tester.runAsync(loadArtRasters);
        await bootToMenu(
          tester,
          size: _size,
          saves: seededSaves(
            level,
            bestStars: {
              for (var l = 1; l < level; l++) 'c${'$l'.padLeft(3, '0')}': 3,
            },
          ),
          storage: FakeSettingsStorage({
            'settings.theme_mode': dark ? 'dark' : 'light',
          }),
        );
        await _settle(tester);
        final tag = '${dark ? 'dark' : 'light'}_$level';
        await _shoot(tester, 'home_$tag');
        for (final tab in ['STORE', 'DEVICES', 'LEVELS']) {
          await tester.tap(find.bySemanticsLabel(RegExp('^$tab tab')).first);
          await _settle(tester);
          await _shoot(tester, '${tab.toLowerCase()}_$tag');
        }
      });
    }
  }
}
