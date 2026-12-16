import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/shared/signature/sig_boosters.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';

import '../../game/board/board_fixtures.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';

void main() {
  setUpAll(loadRealFonts);

  // Phase 18 hardware recording: after a win the settled session is gone,
  // the engine reports every booster "locked", and the tray showed unlock
  // levels (LV n) over the celebration.
  testWidgets('during the victory the booster tray rests, with no unlock '
      'levels', (tester) async {
    await bootToGame(tester);
    for (final p in witnessTaps(active(tester), 1)) {
      await tapCell(tester, p);
    }
    await pumpUntil(tester, find.byType(SigVictory));
    await pumpFrames(tester, total: const Duration(seconds: 1));

    final slots = tester.widgetList<SigToolSlot>(find.byType(SigToolSlot));
    expect(slots, hasLength(5));
    for (final s in slots) {
      expect(s.tool.state, SigToolState.resting, reason: '${s.tool.booster}');
    }
    expect(find.textContaining('LV '), findsNothing);
  });
}
