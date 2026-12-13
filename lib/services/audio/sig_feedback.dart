import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Every moment of Concept D that has sound and haptics.
enum SigSound {
  tap('tap'),
  rotate('rotate'),
  snap('snap'),
  connect('connect'),
  junction('junction'),
  disconnect('disconnect'),
  deviceOn('device_on'),
  wrong('wrong'),
  invalid('invalid'),
  booster('booster'),
  victory('victory'),
  failure('failure'),
  star('star'),
  coin('coin'),
  heartLoss('heart_loss'),
  retry('retry'),
  ui('ui');

  const SigSound(this.file);

  /// File in `assets/audio/sfx/` (original, synthesised; D-054).
  final String file;

  /// The haptic that accompanies the sound, if any.
  SigHaptic get haptic => switch (this) {
    tap || rotate || ui => SigHaptic.none,
    snap || junction || coin => SigHaptic.selection,
    connect || deviceOn || booster || star || retry => SigHaptic.light,
    disconnect || wrong || invalid || failure => SigHaptic.medium,
    victory || heartLoss => SigHaptic.heavy,
  };

  /// Shortest gap before the same sound may start again: rapid taps
  /// restart a tick instead of stacking a wall of noise.
  Duration get retrigger => switch (this) {
    tap || rotate || snap || junction => const Duration(milliseconds: 45),
    _ => const Duration(milliseconds: 90),
  };
}

enum SigHaptic { none, selection, light, medium, heavy }

/// Where gameplay and navigation moments send their sound and haptic.
abstract interface class SigFeedback {
  void play(SigSound sound);
}

/// No sound and no haptics (tests and tools without a platform).
final class SigFeedbackSilent implements SigFeedback {
  const SigFeedbackSilent();

  @override
  void play(SigSound sound) {}
}

/// Silent feedback for tests and evidence captures; it records what fired.
final class SigFeedbackLog implements SigFeedback {
  final List<SigSound> played = [];

  @override
  void play(SigSound sound) => played.add(sound);
}

/// Where sound and haptics finally go; injectable so tests can observe
/// the settings without a platform audio plugin.
typedef SigAudioOut = Future<void> Function(SigSound sound);
typedef SigHapticOut = Future<void> Function(SigHaptic haptic);

/// Plays the original SFX (`assets/audio/sfx/`) and fires platform
/// haptics, honouring the [sound] and [haptics] switches, a per-sound
/// retrigger gap and a voice cap. One player per sound is reused.
final class SigFeedbackLive implements SigFeedback {
  SigFeedbackLive({
    this.sound = true,
    this.haptics = true,
    SigAudioOut? audio,
    SigHapticOut? haptic,
    Duration Function()? clock,
  }) : _audioOut = audio,
       _hapticOut = haptic ?? _platformHaptic,
       _clock = clock ?? _monotonic;

  bool sound;
  bool haptics;

  /// Most sounds playing at once; extra ones are dropped, not queued.
  static const int maxVoices = 6;

  final SigAudioOut? _audioOut;
  final SigHapticOut _hapticOut;
  final Duration Function() _clock;
  final Map<SigSound, Duration> _lastStart = {};
  final Set<Future<void>> _pending = {};

  static final Stopwatch _watch = Stopwatch()..start();
  static Duration _monotonic() => _watch.elapsed;

  /// Sounds currently starting or playing through this sink.
  int get voices => _pending.length;

  @override
  void play(SigSound s) {
    if (sound && _mayStart(s)) {
      final f = (_audioOut ?? _audio)(s);
      _pending.add(f);
      unawaited(f.whenComplete(() => _pending.remove(f)));
    }
    if (haptics && s.haptic != SigHaptic.none) {
      unawaited(_hapticOut(s.haptic));
    }
  }

  bool _mayStart(SigSound s) {
    final now = _clock();
    final last = _lastStart[s];
    if (last != null && now - last < s.retrigger) return false;
    if (_pending.length >= maxVoices) return false;
    _lastStart[s] = now;
    return true;
  }

  /// One reusable player per sound, so rapid taps never pile up players.
  final Map<SigSound, AudioPlayer> _players = {};

  Future<void> _audio(SigSound s) async {
    try {
      final player = _players[s] ??= AudioPlayer()
        ..audioCache = FlameAudio.audioCache
        // Short effects never read their position: no per-frame updates.
        ..positionUpdater = null;
      await player.stop();
      await player.play(
        AssetSource('sfx/${s.file}.wav'),
        volume: 0.8,
        mode: PlayerMode.lowLatency,
      );
    } on PlatformException catch (e) {
      debugPrint('Audio unavailable: ${e.message}');
    } on MissingPluginException catch (e) {
      debugPrint('Audio unavailable: ${e.message}');
    } on TimeoutException catch (e) {
      // A player that never prepares (seen on the emulator) skips one sound.
      debugPrint('Audio timed out: ${s.file} (${e.duration})');
    }
  }

  /// Stops every sound now (the app went to the background).
  Future<void> stopAll() async {
    for (final player in List.of(_players.values)) {
      try {
        await player.stop();
      } on PlatformException catch (e) {
        debugPrint('Audio stop failed: ${e.message}');
      }
    }
  }

  /// Releases every player (call when the app or lab closes).
  Future<void> dispose() async {
    await Future.wait(List.of(_pending));
    final players = List.of(_players.values);
    _players.clear();
    await Future.wait(players.map((p) => p.dispose()));
  }

  /// Platform haptics; platforms without a vibrator ignore the call.
  static Future<void> _platformHaptic(SigHaptic h) => switch (h) {
    SigHaptic.none => Future.value(),
    SigHaptic.selection => HapticFeedback.selectionClick(),
    SigHaptic.light => HapticFeedback.lightImpact(),
    SigHaptic.medium => HapticFeedback.mediumImpact(),
    SigHaptic.heavy => HapticFeedback.heavyImpact(),
  };
}
