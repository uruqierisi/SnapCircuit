import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/features/menu/island/island_layout.dart';
import 'package:snap_circuit/features/menu/island/island_life.dart';
import 'package:snap_circuit/features/menu/island/sig_island_scene.dart';

import '../../helpers/pump_app.dart';

/// The living island (Phase 18.11). With `--dart-define=ISLAND_OUT=<dir>`
/// the scene is also written as PNGs at two moments (host render).
void main() {
  const out = String.fromEnvironment('ISLAND_OUT');

  test('the rotor turns about its hub and comes full circle', () {
    const side = 100.0;
    const hub = Offset(46.22, 31.25);
    for (final angle in [0.0, 1.0, 2.5, 2 * math.pi]) {
      final m = IslandRotorMath.turn(angle, side);
      final moved = MatrixUtils.transformPoint(m, hub);
      expect((moved - hub).distance, lessThan(1e-9), reason: 'hub fixed');
    }
    final full = IslandRotorMath.turn(2 * math.pi, side);
    final tip = MatrixUtils.transformPoint(full, const Offset(40, 0));
    expect((tip - const Offset(40, 0)).distance, lessThan(1e-9));
    final quarter = IslandRotorMath.turn(1, side);
    final turned = MatrixUtils.transformPoint(quarter, const Offset(40, 0));
    expect((turned - const Offset(40, 0)).distance, greaterThan(5));
  });

  test('only earned buildings move', () {
    const early = IslandProgress(completed: 30, world: 0, worldCharge: 0.3);
    expect(early.built, [IslandProp.solar]);
    const all = IslandProgress(completed: 4000, world: 7, worldCharge: 0.5);
    expect(all.built, containsAll([IslandProp.turbine, IslandProp.spire]));
  });

  for (final dark in [false, true]) {
    testWidgets('the full island lives (${dark ? 'dark' : 'light'})', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(411 * 2, 700 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: SigIslandScene(
              progress: const IslandProgress(
                completed: 4000,
                world: 7,
                worldCharge: 0.6,
              ),
              dark: dark,
            ),
          ),
        ),
      );
      await tester.runAsync(() async {
        final context = tester.element(find.byType(SigIslandScene));
        for (final path in [
          ArtAssets.island,
          ArtAssets.propTower,
          ArtAssets.propRotor,
          dark ? ArtAssets.skyNight : ArtAssets.skyDay,
          for (final p in IslandProp.values) ArtAssets.prop(p.name),
          ArtAssets.world(7),
        ]) {
          await precacheImage(AssetImage(path), context);
        }
      });
      await pumpFrames(tester, total: const Duration(milliseconds: 400));
      // Night-graded art is graded once on decode (real time).
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await pumpFrames(tester, total: const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      expect(find.byType(IslandLife), findsOneWidget);
      // Phase 18D Part 2: only Ohmi keeps a grading layer at night; the
      // island, its buildings, its lights and the distant world are graded
      // without per-frame offscreen layers.
      expect(find.byType(ColorFiltered), findsNWidgets(dark ? 1 : 0));
      if (out.isEmpty) return;
      for (final moment in [0, 1]) {
        if (moment == 1) {
          await pumpFrames(tester, total: const Duration(milliseconds: 1500));
        }
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final img = await boundary.toImage(pixelRatio: 2);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          img.dispose();
          final file = File(
            '$out/island_${dark ? 'dark' : 'light'}_t$moment.png',
          )..createSync(recursive: true);
          await file.writeAsBytes(png!.buffer.asUint8List());
        });
      }
    });
  }
}
