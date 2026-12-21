import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/services/audio/sig_voice.dart';

/// A voice that records what the platform would have been asked to do.
final class _FakeVoice implements SigVoice {
  _FakeVoice(this.file);

  final String file;
  int starts = 0;
  int stops = 0;
  bool disposed = false;
  Completer<void>? hold;
  Object? failStart;

  @override
  Future<void> start() async {
    starts++;
    if (failStart case final Object e) throw e;
    await hold?.future;
  }

  @override
  Future<void> stop() async {
    stops++;
    if (failStart case final Object e) throw e;
  }

  @override
  Future<void> dispose() async => disposed = true;
}

/// Loads fake voices, counting loads per file; [fail] makes loads throw.
final class _Loader {
  final Map<String, _FakeVoice> voices = {};
  final Map<String, int> loads = {};
  Completer<void>? gate;
  int fail = 0;

  Future<SigVoice> call(String file) async {
    loads[file] = (loads[file] ?? 0) + 1;
    await gate?.future;
    if (fail > 0) {
      fail--;
      throw TimeoutException('prepare', const Duration(seconds: 30));
    }
    return voices[file] = _FakeVoice(file);
  }
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  var now = Duration.zero;
  late _Loader loader;
  late SigFeedbackLive sink;

  setUp(() {
    now = Duration.zero;
    loader = _Loader();
    sink = SigFeedbackLive(
      haptics: false,
      voices: loader.call,
      clock: () => now,
    );
  });

  test('warm-up loads every sound once; plays only restart it', () async {
    await sink.warmUp();
    // Device voices are rare and load on first play (Phase 17).
    // Every version of every sound (Phase 18F variations), once each.
    expect(
      loader.loads.length,
      SigSound.values
          .where((s) => s.device == null)
          .fold(0, (n, s) => n + s.variants),
    );
    expect(loader.loads.values, everyElement(1));

    for (var i = 0; i < 5; i++) {
      sink.play(SigSound.rotate);
      await _settle();
      now += const Duration(milliseconds: 120);
    }
    expect(loader.loads['rotate'], 1, reason: 'no reload per play');
    // A fixed rotation over the three versions: 1, 2, 3, 1, 2.
    expect(loader.voices['rotate']!.starts, 2);
    expect(loader.voices['rotate_2']!.starts, 2);
    expect(loader.voices['rotate_3']!.starts, 1);
  });

  test('a play during warm-up shares the one load', () async {
    loader.gate = Completer<void>();
    final warm = sink.warmUp();
    sink.play(SigSound.tap);
    loader.gate!.complete();
    await warm;
    await _settle();
    expect(loader.loads['tap'], 1);
    expect(loader.voices['tap']!.starts, 1);
  });

  test('a play while the same sound is still starting is coalesced', () async {
    await sink.warmUp();
    final voice = loader.voices['snap']!..hold = Completer<void>();
    sink.play(SigSound.snap);
    await _settle();
    now += const Duration(milliseconds: 200);
    sink
      ..play(SigSound.snap)
      ..play(SigSound.snap);
    expect(voice.starts, 1);
    expect(sink.coalesced, 2);

    voice.hold!.complete();
    voice.hold = null;
    await _settle();
    now += const Duration(milliseconds: 200);
    sink.play(SigSound.snap);
    await _settle();
    // Starts again once the first landed: the next version in rotation.
    expect(voice.starts, 1);
    expect(
      loader.voices['snap_2']!.starts,
      1,
      reason: 'starts again once the first landed',
    );
  });

  test('other sounds are not blocked by one that is starting', () async {
    await sink.warmUp();
    loader.voices['snap']!.hold = Completer<void>();
    sink
      ..play(SigSound.snap)
      ..play(SigSound.connect);
    await _settle();
    expect(loader.voices['connect']!.starts, 1);
    expect(sink.voices, 1, reason: 'only the held snap is still pending');
  });

  test('a failed load skips one play and is retried on the next', () async {
    loader.fail = 1;
    sink.play(SigSound.coin);
    await _settle();
    await _settle();
    expect(loader.voices['coin'], isNull);
    now += const Duration(milliseconds: 200);
    sink.play(SigSound.coin);
    await _settle();
    await _settle();
    expect(loader.loads['coin'], 2);
    expect(loader.voices['coin']!.starts, 1);
  });

  test('sound switched off while loading never starts', () async {
    loader.gate = Completer<void>();
    sink.play(SigSound.victory);
    sink.sound = false;
    loader.gate!.complete();
    await _settle();
    await _settle();
    expect(loader.voices['victory']!.starts, 0);
  });

  test('a platform failure on start is contained', () async {
    await sink.warmUp();
    loader.voices['wrong']!.failStart = PlatformException(code: 'x');
    sink.play(SigSound.wrong);
    await _settle();
    await _settle();
    expect(sink.voices, 0);
    // stopAll tolerates the same failure.
    await sink.stopAll();
  });

  test('stopAll stops every loaded voice; dispose releases them', () async {
    await sink.warmUp();
    await sink.stopAll();
    expect(loader.voices.values.map((v) => v.stops), everyElement(1));
    await sink.dispose();
    expect(loader.voices.values.map((v) => v.disposed), everyElement(true));
    // After dispose, a play loads afresh rather than using a dead voice.
    now += const Duration(seconds: 1);
    sink.play(SigSound.ui);
    await _settle();
    await _settle();
    expect(loader.loads['ui'], 2);
  });

  test('haptics fire even when the sound is coalesced', () async {
    final buzz = <SigHaptic>[];
    final s = SigFeedbackLive(
      voices: loader.call,
      haptic: (h) async => buzz.add(h),
      clock: () => now,
    );
    await s.warmUp();
    loader.voices['star']!.hold = Completer<void>();
    s.play(SigSound.star);
    now += const Duration(milliseconds: 200);
    s.play(SigSound.star);
    expect(buzz, [SigHaptic.light, SigHaptic.light]);
  });
}
