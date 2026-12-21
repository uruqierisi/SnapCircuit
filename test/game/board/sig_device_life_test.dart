import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/board/sig_device_ink.dart';
import 'package:snap_circuit/game/board/sig_device_life.dart';
import 'package:snap_circuit/game/board/sig_device_life_ink.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';

/// Phase 18F §8: every device has a power-up and a shutdown personality,
/// drawn on its own anatomy, and reduced motion holds it still.
void main() {
  test('every device model has authored parts inside its art box', () {
    for (final m in DeviceModel.values) {
      final spots = SigDeviceLife.spots[m];
      expect(spots, isNotNull, reason: '$m has no personality');
      expect(spots, isNotEmpty);
      for (final s in spots!) {
        expect(s.at.dx.abs(), lessThanOrEqualTo(1), reason: '$m');
        expect(s.at.dy.abs(), lessThanOrEqualTo(1), reason: '$m');
        expect(s.size, inExclusiveRange(0, 1), reason: '$m');
        expect(s.delay, inInclusiveRange(0, 0.4), reason: '$m');
      }
    }
  });

  test('a device keeps animating through its shutdown, then rests', () {
    const base = SigDeviceState(device: DeviceModel.fan, channel: 1);
    expect(base.animated, isFalse);
    const down = SigDeviceState(
      device: DeviceModel.fan,
      channel: 1,
      offFor: 0.3,
    );
    expect(down.animated, isTrue);
    const rested = SigDeviceState(
      device: DeviceModel.fan,
      channel: 1,
      offFor: SigDeviceLife.shutdown + 0.05,
    );
    expect(rested.animated, isFalse);
  });

  test('rotors spin up from rest and coast down to a stop', () {
    final (a0, s0) = LifeInk.spin(0, null);
    expect(a0, 0);
    expect(s0, 0);
    var last = -1.0;
    for (var t = 0.0; t <= 2; t += 0.05) {
      final (a, s) = LifeInk.spin(t, null);
      expect(a, greaterThanOrEqualTo(last));
      expect(s, inInclusiveRange(0, 1));
      last = a;
    }
    final (_, full) = LifeInk.spin(SigDeviceLife.spinUp, null);
    expect(full, 1);
    var prev = -1.0;
    for (var t = 0.0; t <= SigDeviceLife.shutdown; t += 0.05) {
      final (a, s) = LifeInk.spin(null, t);
      expect(a, greaterThanOrEqualTo(prev), reason: 'never spins backwards');
      prev = a;
      expect(s, inInclusiveRange(0, 1));
    }
    final (_, stopped) = LifeInk.spin(null, SigDeviceLife.shutdown);
    expect(stopped, closeTo(0, 1e-9));
  });

  test('start-up lift rises and settles back to rest without squash', () {
    expect(SigDeviceLife.lift(null), 0);
    expect(SigDeviceLife.lift(0), 0);
    expect(SigDeviceLife.lift(SigDeviceLife.startLength / 2), lessThan(0));
    expect(SigDeviceLife.lift(SigDeviceLife.startLength), 0);
  });

  test('every model paints power-up, running, shutdown and calm', () {
    for (final palette in [SignaturePalette.light, SignaturePalette.darkMode]) {
      for (final m in DeviceModel.values) {
        for (final s in [
          for (final t in [0.0, 0.1, 0.3, 0.7, 2.0])
            SigDeviceState(device: m, channel: 1, lit: 1, since: t, time: t),
          for (final t in [0.0, 0.2, 0.5, 0.85])
            SigDeviceState(device: m, channel: 1, offFor: t, time: t),
          SigDeviceState(device: m, channel: 1, lit: 1, time: 3, calm: true),
          SigDeviceState(device: m, channel: 1, lit: 1, wrong: true),
        ]) {
          final rec = PictureRecorder();
          final canvas = Canvas(rec);
          SigDeviceLife.paint(
            DeviceInk(canvas, palette, s, palette.energy[1], detail: false),
          );
          rec.endRecording().dispose();
        }
      }
    }
  });
}
