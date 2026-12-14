// Dev-only (Phase 18.5): victory and failure panels with Ohmi, at the
// smallest supported width and a common one. See island_preview_test.dart.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/shared/signature/sig_failure.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';

import '../test/helpers/real_fonts.dart';

void main() {
  setUpAll(loadRealFonts);
  for (final width in [320.0, 412.0]) {
    for (final dark in [false, true]) {
      testWidgets('panels w=$width dark=$dark', (tester) async {
        await tester.binding.setSurfaceSize(Size(width * 2 + 8, 560));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final p = dark ? SignaturePalette.darkMode : SignaturePalette.light;
        await tester.pumpWidget(Container());
        await tester.runAsync(() async {
          final context = tester.element(find.byType(Container));
          for (final pose in [MascotPose.cheer, MascotPose.worried]) {
            await precacheImage(AssetImage(ArtAssets.mascot(pose)), context);
          }
        });
        Widget frame(Widget panel) => SizedBox(
          width: width,
          height: 560,
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: p.backgroundTop)),
              Positioned(left: 0, right: 0, bottom: 0, child: panel),
            ],
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Row(
              children: [
                frame(
                  SigVictory(
                    palette: p,
                    t: 1,
                    level: 42,
                    stars: 3,
                    movesUsed: 9,
                    moveBudget: 14,
                    goals: const [],
                    reward: 30,
                    time: 2,
                    still: true,
                  ),
                ),
                const SizedBox(width: 8),
                frame(
                  SigFailure(
                    palette: p,
                    t: 1,
                    goals: const [],
                    lives: 3,
                    time: 2,
                    still: true,
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pump();
        await expectLater(
          find.byType(Row).first,
          matchesGoldenFile(
            'goldens/panels_${width.round()}_${dark ? 'dark' : 'light'}.png',
          ),
        );
      });
    }
  }
}
