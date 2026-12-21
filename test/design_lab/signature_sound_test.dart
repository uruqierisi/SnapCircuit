import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

/// A sink whose audio and haptic outputs are recorded, with a manual clock.
({SigFeedbackLive sink, List<SigSound> sounds, List<SigHaptic> haptics}) _sink({
  bool sound = true,
  bool haptics = true,
  Duration Function()? clock,
}) {
  final sounds = <SigSound>[];
  final buzz = <SigHaptic>[];
  final sink = SigFeedbackLive(
    sound: sound,
    haptics: haptics,
    audio: (s) async => sounds.add(s),
    haptic: (h) async => buzz.add(h),
    clock: clock ?? () => Duration.zero,
  );
  return (sink: sink, sounds: sounds, haptics: buzz);
}

void main() {
  test('every sound has its original asset on disk', () {
    for (final s in SigSound.values) {
      for (var i = 0; i < s.variants; i++) {
        final f = File('assets/audio/sfx/${s.fileOf(i)}.wav');
        expect(f.existsSync(), isTrue, reason: s.fileOf(i));
        expect(f.lengthSync(), greaterThan(1000), reason: s.fileOf(i));
      }
    }
  });

  test('sound off plays nothing; haptics still follow their switch', () {
    final t = _sink(sound: false);
    t.sink.play(SigSound.victory);
    expect(t.sounds, isEmpty);
    expect(t.haptics, [SigHaptic.heavy]);
  });

  test('haptics off fires no haptic; sound still plays', () {
    final t = _sink(haptics: false);
    t.sink.play(SigSound.victory);
    expect(t.sounds, [SigSound.victory]);
    expect(t.haptics, isEmpty);
  });

  test('switches apply immediately when changed at runtime', () {
    var now = Duration.zero;
    final t = _sink(clock: () => now);
    t.sink
      ..play(SigSound.connect)
      ..sound = false;
    now += const Duration(seconds: 1);
    t.sink.play(SigSound.connect);
    expect(t.sounds, [SigSound.connect]);
  });

  test('rapid repeats of one sound are limited by its retrigger gap', () async {
    var now = Duration.zero;
    final t = _sink(clock: () => now);
    for (var i = 0; i < 10; i++) {
      t.sink.play(SigSound.tap);
      now += const Duration(milliseconds: 10);
      // Each start reaches the platform before the next tap (real pace).
      await Future<void>.delayed(Duration.zero);
    }
    // 100 ms of taps at a 45 ms gap: at most three ticks start.
    expect(t.sounds.length, inInclusiveRange(2, 3));
  });

  test('ticks carry no haptic; faults and rewards do', () {
    expect(SigSound.tap.haptic, SigHaptic.none);
    expect(SigSound.rotate.haptic, SigHaptic.none);
    expect(SigSound.invalid.haptic, SigHaptic.medium);
    expect(SigSound.victory.haptic, SigHaptic.heavy);
  });

  test('no more than maxVoices sounds play at once', () {
    final started = <SigSound>[];
    final sink = SigFeedbackLive(
      haptics: false,
      audio: (s) {
        started.add(s);
        return Completer<void>().future;
      },
      clock: () => Duration.zero,
    );
    for (final s in SigSound.values) {
      sink.play(s);
    }
    expect(started, hasLength(SigFeedbackLive.maxVoices));
    expect(sink.voices, SigFeedbackLive.maxVoices);
  });
}
