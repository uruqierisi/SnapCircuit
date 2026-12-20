import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/features/gameplay/sig_cue_sound.dart';
import 'package:snap_circuit/game/board/sig_energy.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

import '../../helpers/pump_app.dart';
import 'board_fixtures.dart';

/// Phase 18D: several devices lit by one move answer with a rising chain
/// of notes, a beat apart, in flow order; never stacked, never repeated.
void main() {
  test('each later device of one move climbs a step', () {
    expect(SigEnergy.chainCue(0), SigCue.deviceOn);
    expect(SigEnergy.chainCue(1), SigCue.deviceChain);
    expect(SigEnergy.chainCue(2), SigCue.deviceChainHigh);
    expect(SigEnergy.chainCue(7), SigCue.deviceChainHigh);
    expect(soundOfCue(SigCue.deviceChain), SigSound.deviceChain);
    expect(soundOfCue(SigCue.deviceChainHigh), SigSound.deviceChainHigh);
  });

  test('a move lighting several devices plays one rising note each', () {
    final campaign = bundledCampaign();
    var checked = 0;
    for (var n = 1; n <= 300 && checked < 5; n++) {
      final level = campaign.byNumber(n);
      if (level == null) continue;
      final start = LabScene.start(level);
      final solved = start.afterSolutionTaps(1 << 20);
      int lit(LabScene s) => s.puzzle.receivers
          .where((r) => s.analysis.receiverState(r.id) == ReceiverState.powered)
          .length;
      final fresh = lit(solved) - lit(start);
      if (lit(start) != 0 || fresh < 2) continue;
      final e = SigEnergy()..update(start, 0, instant: true);
      e.update(solved, 10);
      final cues = <(double, SigCue)>[];
      for (var t = 10.0; t < 14; t += 0.01) {
        for (final c in e.due(t)) {
          cues.add((t, c));
        }
      }
      final notes = cues
          .where(
            (c) => const {
              SigCue.deviceOn,
              SigCue.deviceChain,
              SigCue.deviceChainHigh,
            }.contains(c.$2),
          )
          .toList();
      expect(notes.length, fresh, reason: 'level $n');
      expect(notes.first.$2, SigCue.deviceOn);
      expect(notes[1].$2, SigCue.deviceChain);
      for (var i = 1; i < notes.length; i++) {
        expect(
          notes[i].$1 - notes[i - 1].$1,
          greaterThanOrEqualTo(SigEnergy.chainGap - 0.011),
          reason: 'level $n note $i',
        );
      }
      checked++;
    }
    expect(checked, greaterThan(0), reason: 'no multi-device level found');
  });

  test('the countdown speaks at three, two and one moves only', () {
    expect(lowMovesCue(null), isNull);
    // Spend moves on one tile (four turns bring it back, so the board
    // stays unsolved) and read the cue at each count.
    var s = sessionFor(30);
    final cell = s.puzzle.board.positions.firstWhere(
      (p) => !s.puzzle.board.tileAt(p).locked,
    );
    final heard = <int, SigSound?>{};
    while (s.movesLeft > 0 && !s.phase.isTerminal) {
      s = rotated(s, cell);
      heard[s.movesLeft] = lowMovesCue(s);
    }
    for (final MapEntry(key: left, value: cue) in heard.entries) {
      final expected = s.phase.isTerminal && left == s.movesLeft
          ? null
          : switch (left) {
              1 => SigSound.movesLast,
              2 || 3 => SigSound.movesLow,
              _ => null,
            };
      expect(cue, expected, reason: '$left moves left');
    }
    expect(heard.containsKey(3), isTrue);
  });
}
