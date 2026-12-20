import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/gameplay/sig_cue_sound.dart';
import 'package:snap_circuit/game/board/sig_energy.dart';
import 'package:snap_circuit/game/energy/energy_kind.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

/// Phase 18E: a connection speaks in its energy identity's voice; every
/// identity has its own, and the Power Charge events have theirs.
void main() {
  test('each identity connects with its own sound', () {
    final sounds = {for (final k in EnergyKind.values) connectSoundOf(k)};
    expect(sounds, hasLength(EnergyKind.values.length));
    expect(sounds, isNot(contains(SigSound.connect)));
    for (final k in EnergyKind.values) {
      expect(soundOfCue(SigCue.connect, kind: k), connectSoundOf(k));
      expect(connectSoundOf(k).haptic, SigSound.connect.haptic);
    }
  });

  test('without an identity the classic connect plays', () {
    expect(soundOfCue(SigCue.connect), SigSound.connect);
    expect(
      soundOfCue(SigCue.junction, kind: EnergyKind.reactorRed),
      SigSound.junction,
    );
  });

  test('every new sound has its file', () {
    for (final s in [
      for (final k in EnergyKind.values) connectSoundOf(k),
      SigSound.chargeFill,
      SigSound.chargeMilestone,
      SigSound.chargeComplete,
    ]) {
      expect(File('assets/audio/sfx/${s.file}.wav').existsSync(), isTrue);
    }
  });
}
