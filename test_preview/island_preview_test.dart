// Dev-only art preview (Phase 18): renders illustrated scenes to PNG so
// layout and anchors can be checked off-device. Not part of `flutter test`
// (lives outside test/). Run:
//   flutter test test_preview/island_preview_test.dart --update-goldens
// Output: test_preview/goldens/*.png (gitignored).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/features/menu/island/island_layout.dart';
import 'package:snap_circuit/features/menu/island/sig_island_scene.dart';

Future<void> _precache(WidgetTester tester, List<String> names) async {
  await tester.runAsync(() async {
    final context = tester.element(find.byType(Container).first);
    for (final n in names) {
      await precacheImage(AssetImage(n), context);
    }
  });
}

void main() {
  for (final dark in [false, true]) {
    for (final completed in [0, 300, 4000]) {
      testWidgets('island dark=$dark completed=$completed', (tester) async {
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 2.625;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(Container());
        final progress = IslandProgress(
          completed: completed,
          world: completed ~/ 500,
          worldCharge: (completed % 500) / 500,
        );
        await _precache(tester, [
          if (dark) ArtAssets.skyNight else ArtAssets.skyDay,
          ArtAssets.island,
          ArtAssets.world(progress.world),
          ArtAssets.mascot(MascotPose.idle),
          for (final p in progress.built) ArtAssets.prop(p.name),
        ]);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            home: SigIslandScene(progress: progress, dark: dark, still: true),
          ),
        );
        await tester.pump();
        await expectLater(
          find.byType(SigIslandScene),
          matchesGoldenFile(
            'goldens/island_${dark ? 'dark' : 'light'}_$completed.png',
          ),
        );
      });
    }
  }
}
