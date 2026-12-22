import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/services/audio/sig_voice.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';
import 'package:snap_circuit/shared/signature/sig_victory_moment.dart';

/// Phase 18F.1 §13.2: the victory layers are separated in time and
/// trimmed so they never stack into a near-full-scale peak.
void main() {
  test('the moment sting starts after the last star chime lands', () {
    const sequenceMs = 2400;
    final lastStar = SigVictoryTimeline.starLands(2);
    const moment = SigMomentTimeline.momentStart;
    expect(moment, greaterThan(lastStar));
    // At least 80 ms apart, so two attacks never coincide.
    expect((moment - lastStar) * sequenceMs, greaterThanOrEqualTo(80));
    // And before the coins start flying.
    expect(moment, lessThan(SigVictoryTimeline.coinStart));
  });

  test('every trim names a shipped sound and only lowers it', () {
    for (final MapEntry(:key, :value) in AudioplayersVoice.trim.entries) {
      expect(
        File('assets/audio/sfx/$key.wav').existsSync(),
        isTrue,
        reason: key,
      );
      expect(value, inExclusiveRange(0, 1), reason: key);
    }
    expect(AudioplayersVoice.volumeOf('tap'), AudioplayersVoice.volume);
    expect(
      AudioplayersVoice.volumeOf('moment_perfect'),
      lessThan(AudioplayersVoice.volume),
    );
  });
}
