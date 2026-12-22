import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/shared/signature/sig_still.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';

import '../../game/board/board_fixtures.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';

/// Phase 18D Part 2: the settled HUD, booster tray and victory panel each
/// paint from one raster. Anything inside them that repaints or lays out
/// again every frame (a clock-driven painter, a fractional `Opacity`, a
/// rebuilt `LayoutBuilder`) silently undoes that, which on the OPPO A72
/// cost several fps on every gameplay frame.
List<RenderSigStill> _stills(WidgetTester tester) => [
  for (final e in find.byType(SigStill).evaluate())
    e.renderObject! as RenderSigStill,
];

/// Pumps 60 Hz frames until every [SigStill] shows its snapshot (at most
/// two seconds: entrance animations may still be finishing).
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 120; i++) {
    if (_stills(tester).every((s) => s.showsSnapshot)) return;
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  setUpAll(loadRealFonts);

  // Level 5 unlocks Hint: the tray shows its NEW tag while idle (18F.1).
  for (final number in [1, 5, 20]) {
    testWidgets('level $number: HUD, tray and victory settle into rasters', (
      tester,
    ) async {
      await tester.runAsync(loadArtRasters);
      await bootToGame(tester, saves: seededSaves(number));
      await pumpFrames(tester, total: const Duration(seconds: 3));
      await _settle(tester);
      final idle = _stills(tester);
      expect(idle, hasLength(2), reason: 'HUD and tray');
      for (final s in idle) {
        expect(s.showsSnapshot, isTrue, reason: 'idle ${s.size}');
      }
      for (final p in witnessTaps(active(tester), number)) {
        await tapCell(tester, p);
      }
      await pumpUntil(tester, find.byType(SigVictory));
      await pumpFrames(tester, total: const Duration(seconds: 9));
      await _settle(tester);
      final held = _stills(tester);
      expect(held, hasLength(3));
      for (final s in held) {
        expect(s.showsSnapshot, isTrue, reason: 'held ${s.size}');
      }
      expect(tester.takeException(), isNull);
    });
  }
}
