import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/game/board/sig_energy.dart';

import '../../helpers/pump_app.dart';

/// Phase 18E: breaking a circuit drops power at once (the engine's
/// state), then a short discharge: at most a few sparks a beat apart
/// while the light falls. Never when the board is shown settled.
void main() {
  final level = bundledCampaign().byNumber(10)!;
  final start = LabScene.start(level);
  final solved = start.afterSolutionTaps(1 << 20);

  test('a break sparks briefly where power drops, then fades', () {
    final e = SigEnergy()..update(solved, 0, instant: true);
    final before = e.sparks.length;
    e.update(start, 5);
    final discharge = e.sparks.length - before;
    expect(discharge, inInclusiveRange(1, SigEnergy.maxDischarges));
    final times = [for (final s in e.sparks.skip(before)) s.at];
    for (var i = 1; i < times.length; i++) {
      expect(times[i] - times[i - 1], closeTo(SigEnergy.dischargeGap, 1e-9));
    }
    // Power is off in the logic at once; the light is gone within `fall`.
    for (final pos in start.board.positions) {
      if (start.analysis.channelsAt(pos).isNotEmpty) continue;
      final (lit, _) = e.tile(pos, 5 + SigEnergy.fall + 0.001);
      expect(lit, 0, reason: '$pos');
    }
  });

  test('no discharge when the board is shown settled', () {
    final e = SigEnergy()..update(solved, 0, instant: true);
    final before = e.sparks.length;
    e.update(start, 5, instant: true);
    expect(e.sparks.length, before);
  });
}
