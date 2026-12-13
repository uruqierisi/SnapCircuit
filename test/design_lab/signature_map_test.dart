import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/design_lab/signature/sig_map.dart';
import 'package:snap_circuit/design_lab/signature/sig_progress_preview.dart';

import '../helpers/pump_app.dart';
import '../helpers/real_fonts.dart';

void main() {
  setUpAll(loadRealFonts);

  test('preview progress is consistent across menu, map and collection', () {
    expect(SigProgressPreview.sectors * SigProgressPreview.sectorSize, 100);
    expect(SigProgressPreview.sectorNames, hasLength(10));
    expect(
      SigProgressPreview.unlockedDevices,
      SigProgressPreview.sectorOf(SigProgressPreview.current),
    );
    for (var l = 1; l <= 100; l++) {
      final stars = SigProgressPreview.starsOf(l);
      expect(
        stars,
        l < SigProgressPreview.current ? inInclusiveRange(1, 3) : 0,
      );
    }
  });

  testWidgets('the map opens on the current level and reaches all 100', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 851) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final handle = tester.ensureSemantics();
    for (final p in const [SignaturePalette.light, SignaturePalette.darkMode]) {
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: Scaffold(body: SigLevelMap(palette: p)),
        ),
      );
      await pumpFrames(tester, total: const Duration(milliseconds: 200));
      expect(
        find.bySemanticsLabel('Level ${SigProgressPreview.current}, play'),
        findsOneWidget,
      );
      final seen = <int>{};
      void collect() {
        for (var l = 1; l <= 100; l++) {
          if (find
              .bySemanticsLabel(RegExp('^Level $l[, ]'))
              .evaluate()
              .isNotEmpty) {
            seen.add(l);
          }
        }
      }

      final list = find.byType(Scrollable).first;
      // Down to level 1, then up to level 100.
      for (var i = 0; i < 12; i++) {
        collect();
        await tester.drag(list, const Offset(0, -700));
        await pumpFrames(tester, total: const Duration(milliseconds: 50));
      }
      for (var i = 0; i < 30; i++) {
        collect();
        await tester.drag(list, const Offset(0, 700));
        await pumpFrames(tester, total: const Duration(milliseconds: 50));
      }
      collect();
      expect(seen, {for (var l = 1; l <= 100; l++) l});
      expect(tester.takeException(), isNull);
    }
    handle.dispose();
  });
}
