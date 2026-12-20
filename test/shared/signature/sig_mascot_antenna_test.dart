import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_antenna.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';

/// Phase 18E: Ohmi's antenna answers the mood without changing the art.
void main() {
  test('every pose has a measured antenna tip on the artwork', () {
    for (final pose in MascotPose.values) {
      final tip = MascotAntenna.tip[pose];
      expect(tip, isNotNull, reason: '$pose');
      expect(tip!.dx, inExclusiveRange(0, 1));
      expect(tip.dy, lessThan(0.1), reason: 'the antenna is at the top');
    }
  });

  test('excitement brightens it, sadness and sleep let it go dim', () {
    for (final h in [-1.0, 0.0, 1.0]) {
      final star = MascotAntenna.glowOf(MascotEmote.starstruck, h);
      final calm = MascotAntenna.glowOf(MascotEmote.thinking, h);
      expect(star, greaterThan(calm));
      expect(MascotAntenna.glowOf(MascotEmote.sad, h), 0);
      expect(MascotAntenna.glowOf(MascotEmote.sleepy, h), 0);
      for (final e in MascotEmote.values) {
        expect(MascotAntenna.glowOf(e, h), inInclusiveRange(0, 1));
      }
    }
  });

  test('it pulses with the hover clock, never flickers', () {
    final low = MascotAntenna.glowOf(MascotEmote.starstruck, -1);
    final high = MascotAntenna.glowOf(MascotEmote.starstruck, 1);
    expect(high - low, inInclusiveRange(0.2, 0.5));
  });
}
