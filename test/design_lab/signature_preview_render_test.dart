import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/design_lab/signature/sig_scenes.dart';
import 'package:snap_circuit/design_lab/signature/sig_showcase.dart';

import '../helpers/pump_app.dart';
import '../helpers/real_fonts.dart';

/// Renders Concept D previews to PNG on the host for fast design review:
/// `flutter test test/design_lab/signature_preview_render_test.dart
/// --dart-define=SIG_PREVIEW=09,15 --dart-define=SIG_OUT=build/preview`.
/// `SIG_PREVIEW=all` renders every shot. Without `SIG_PREVIEW` it renders
/// one shot per theme as a smoke test and writes nothing.
///
/// Host renders use the test rasteriser at a phone-sized logical viewport
/// (411 × 914 dp, no system insets): a design aid, not device evidence.
void main() {
  const only = String.fromEnvironment('SIG_PREVIEW');
  const out = String.fromEnvironment('SIG_OUT', defaultValue: 'build/preview');
  setUpAll(loadRealFonts);

  testWidgets('Concept D preview render', (tester) async {
    tester.view.physicalSize = const Size(411 * 2, 914 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final shots = SigShowcase(SigScenes(bundledCampaign())).shots();
    final filter = only.isEmpty || only == 'all'
        ? const <String>[]
        : only.split(',');
    final chosen = only.isEmpty
        ? shots.take(1)
        : shots.where((s) => filter.isEmpty || filter.any(s.name.startsWith));
    for (final s in chosen) {
      for (final p in const [
        SignaturePalette.light,
        SignaturePalette.darkMode,
      ]) {
        final key = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            debugShowCheckedModeBanner: false,
            home: RepaintBoundary(
              key: key,
              child: Scaffold(body: s.build(p)),
            ),
          ),
        );
        await pumpFrames(tester, total: s.settle);
        expect(tester.takeException(), isNull, reason: s.name);
        if (only.isEmpty) continue;
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final img = await boundary.toImage(pixelRatio: 2);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          img.dispose();
          final file = File('$out/${s.name}_${p.dark ? 'dark' : 'light'}.png')
            ..createSync(recursive: true);
          await file.writeAsBytes(png!.buffer.asUint8List());
        });
      }
    }
  });
}
