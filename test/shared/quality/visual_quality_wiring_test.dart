import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/menu/island/sig_island_scene.dart';
import 'package:snap_circuit/game/feel/visual_quality.dart';
import 'package:snap_circuit/shared/quality/visual_quality_provider.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sig_app.dart';

/// Phase 18F §19 (PERF-004): while frames run long, steady decoration
/// yields (the board's ambient layer, the Home island); it comes back
/// when the device keeps up.
void main() {
  VisualQualityController quality(WidgetTester tester) =>
      container(tester).read(visualQualityProvider.notifier);

  testWidgets('the Home island holds still under reduced quality', (
    tester,
  ) async {
    await bootToMenu(tester);
    SigIslandScene island() =>
        tester.widget<SigIslandScene>(find.byType(SigIslandScene));
    expect(island().still, isFalse);
    quality(tester).state = VisualQuality.reduced;
    await pumpFrames(tester);
    expect(island().still, isTrue);
    quality(tester).state = VisualQuality.full;
    await pumpFrames(tester);
    expect(island().still, isFalse);
  });

  testWidgets('the board drops its ambient layer, then restores it', (
    tester,
  ) async {
    await bootToGame(tester);
    expect(sigGame(tester).decor, isTrue);
    quality(tester).state = VisualQuality.reduced;
    await pumpFrames(tester);
    expect(sigGame(tester).decor, isFalse);
    // Essential feedback stays: the board still animates its turns.
    expect(sigGame(tester).reducedMotion, isFalse);
    quality(tester).state = VisualQuality.full;
    await pumpFrames(tester);
    expect(sigGame(tester).decor, isTrue);
  });
}
