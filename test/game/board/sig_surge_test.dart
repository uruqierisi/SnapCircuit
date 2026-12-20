import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/game/board/sig_board_static.dart';

import '../../helpers/pump_app.dart';

/// Phase 18E: the victory surge runs 250–450 ms on every board, shallow
/// or deep, and never faster than the classic step on small boards.
void main() {
  test('the surge lasts 250–450 ms on every kind of board', () {
    final campaign = bundledCampaign();
    var deepest = 0;
    var checked = 0;
    for (var n = 1; n <= 100; n++) {
      final level = campaign.byNumber(n);
      if (level == null) continue;
      checked++;
      final scene = LabScene.start(level).afterSolutionTaps(1 << 20);
      final length = SigBoardStatic.surgeLength(scene);
      expect(length, inInclusiveRange(0.25, 0.45), reason: 'level $n');
      expect(
        SigBoardStatic.surgeStepOf(scene),
        lessThanOrEqualTo(SigBoardStatic.surgeStep),
      );
      final d = SigBoardStatic.deepestOf(scene);
      if (d > deepest) deepest = d;
    }
    expect(checked, 100);
    expect(deepest, greaterThan(4), reason: 'a deep board was checked');
  });

  test('the bound holds for any depth', () {
    const half = SigBoardStatic.surgeHalf;
    // Depth d runs d * min(step, spread / d) <= spread.
    expect(SigBoardStatic.surgeSpread + 2 * half, lessThanOrEqualTo(0.45));
    // One step at depth 1 already reaches 250 ms.
    expect(SigBoardStatic.surgeStep + 2 * half, greaterThanOrEqualTo(0.25));
  });
}
