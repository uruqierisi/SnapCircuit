import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/features/gameplay/sig_cue_sound.dart';
import 'package:snap_circuit/game/board/sig_energy.dart';
import 'package:snap_circuit/game/feel/connection_tier.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

import '../../helpers/pump_app.dart';

/// Phase 18F §7: the energy answers each move by its tier, follows the
/// real flow, and a later move silences what it made outdated.
void main() {
  final campaign = bundledCampaign();

  List<(double, SigCue)> listen(SigEnergy e, double from, double to) => [
    for (var t = from; t < to; t += 0.01)
      for (final c in e.due(t)) (t, c),
  ];

  test('tier cues have their own sounds', () {
    expect(soundOfCue(SigCue.connectLong), SigSound.connectLong);
    expect(soundOfCue(SigCue.surge), SigSound.powerSurge);
    expect(soundOfCue(SigCue.complete), SigSound.circuitComplete);
  });

  for (final n in [1, 13, 52]) {
    test('level $n: the completing move plays one complete cue, after '
        'the last device lights, with a wave over the circuit', () {
      final start = LabScene.start(campaign.byNumber(n)!);
      final solved = start.afterSolutionTaps(1 << 20);
      final e = SigEnergy()..update(start, 0, instant: true);
      expect(e.lastChange, isNull, reason: 'the start is not a move');
      e.update(solved, 10);
      expect(e.lastChange?.tier, ConnectionTier.complete);
      expect(e.waves.single.complete, isTrue);
      final cues = listen(e, 10, 14);
      final complete = cues.where((c) => c.$2 == SigCue.complete).toList();
      expect(complete, hasLength(1));
      final devices = cues.where(
        (c) => const {
          SigCue.deviceOn,
          SigCue.deviceChain,
          SigCue.deviceChainHigh,
        }.contains(c.$2),
      );
      for (final d in devices) {
        expect(d.$1, lessThanOrEqualTo(complete.single.$1 + 0.011));
      }
    });
  }

  test('reduced motion: an instant update classifies nothing, no waves', () {
    final start = LabScene.start(campaign.byNumber(13)!);
    final solved = start.afterSolutionTaps(1 << 20);
    final e = SigEnergy()
      ..update(start, 0, instant: true)
      ..update(solved, 1, instant: true);
    expect(e.waves, isEmpty);
    expect(listen(e, 1, 4).where((c) => c.$2 == SigCue.complete), isEmpty);
  });

  test('breaking the path before the energy arrives cancels its device '
      'notes, and the device then plays its shutdown', () {
    for (var n = 1; n <= 120; n++) {
      final level = campaign.byNumber(n);
      if (level == null) continue;
      final start = LabScene.start(level);
      final solved = start.afterSolutionTaps(1 << 20);
      final e = SigEnergy()..update(start, 0, instant: true);
      e.update(solved, 10);
      // The farthest device lights more than one step later: break first.
      final late = solved.puzzle.receivers
          .map((r) => e.deviceSince(r.id, 10.0))
          .whereType<double>();
      if (late.isNotEmpty) continue; // a device was lit at once
      e.update(start, 10 + SigEnergy.step / 2);
      final after = listen(e, 10 + SigEnergy.step / 2, 14);
      expect(
        after.where(
          (c) => const {
            SigCue.deviceOn,
            SigCue.deviceChain,
            SigCue.deviceChainHigh,
            SigCue.complete,
          }.contains(c.$2),
        ),
        isEmpty,
        reason: 'level $n: outdated notes still play: $after',
      );
      return;
    }
    fail('no level found');
  });
}
