import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/progression/sig_map.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';

/// The level map at a mid-campaign level, both themes (Phase 18.11).
/// With `--dart-define=MAP_OUT=<dir>` it is written as PNGs (host render).
void main() {
  const out = String.fromEnvironment('MAP_OUT');
  setUpAll(loadRealFonts);

  ProgressView at(int current) => ProgressView(
    levels: CampaignStructure.levels,
    unlockedLevel: current,
    stars: [
      for (var n = 1; n <= CampaignStructure.levels; n++)
        n < current ? 1 + n % 3 : 0,
    ],
  );

  for (final (p, level) in const [
    (SignaturePalette.light, 146),
    (SignaturePalette.darkMode, 146),
    (SignaturePalette.light, 496),
    (SignaturePalette.darkMode, 496),
  ]) {
    final theme = p.dark ? 'dark' : 'light';
    testWidgets('map renders around level $level ($theme)', (tester) async {
      tester.view.physicalSize = const Size(393, 851) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: SigLevelMap(palette: p, progress: at(level), still: true),
            ),
          ),
        ),
      );
      await tester.runAsync(() async {
        final context = tester.element(find.byType(SigLevelMap));
        for (final (path, width) in [
          (ArtAssets.world(0), 288),
          (ArtAssets.beacon, 288),
          (ArtAssets.signpost, 288),
          (ArtAssets.worldGate, 300),
        ]) {
          await precacheImage(
            ResizeImage(AssetImage(path), width: width),
            context,
          );
        }
      });
      await pumpFrames(tester, total: const Duration(milliseconds: 600));
      expect(tester.takeException(), isNull);
      if (level == 496) {
        expect(find.text('WORLD GATE'), findsOneWidget);
      }
      if (out.isEmpty) return;
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final img = await boundary.toImage(pixelRatio: 2);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        img.dispose();
        final file = File('$out/map_${theme}_$level.png')
          ..createSync(recursive: true);
        await file.writeAsBytes(png!.buffer.asUint8List());
      });
    });
  }
}
