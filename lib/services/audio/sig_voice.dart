import 'package:flame_audio/flame_audio.dart';

/// One short sound, loaded once and restarted on every play.
abstract interface class SigVoice {
  /// Plays the sound from the start (cutting off a previous play).
  Future<void> start();

  /// Silences the sound now.
  Future<void> stop();

  /// Releases the platform resources.
  Future<void> dispose();
}

/// Loads the voice for `assets/audio/sfx/<file>.wav`.
typedef SigVoiceLoader = Future<SigVoice> Function(String file);

/// A preloaded low-latency (Android SoundPool) player.
///
/// Everything that does not change between plays (mode, audio context,
/// release mode, volume, source) is sent to the platform once at load
/// time, so a play costs two platform calls (stop, resume) instead of
/// five plus an audio-focus request (Phase 6, D-056).
final class AudioplayersVoice implements SigVoice {
  AudioplayersVoice._(this._player);

  final AudioPlayer _player;

  /// Effect volume (the original mix level of Phase 5.4).
  static const double volume = 0.8;

  /// Short effects mix over the player's own music and never take audio
  /// focus, so a tap neither pauses other apps nor waits on the system.
  static final AudioContext _context = AudioContextConfig(
    focus: AudioContextConfigFocus.mixWithOthers,
  ).build();

  /// Loads `sfx/<file>.wav` through [cache] (the game's asset cache by
  /// default; tests pass their own).
  static Future<SigVoice> load(String file, {AudioCache? cache}) async {
    final player = AudioPlayer()
      ..audioCache = cache ?? FlameAudio.audioCache
      // Short effects never read their position: no per-frame updates.
      ..positionUpdater = null;
    try {
      await player.setAudioContext(_context);
      await player.setPlayerMode(PlayerMode.lowLatency);
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(volume);
      await player.setSource(AssetSource('sfx/$file.wav'));
      return AudioplayersVoice._(player);
    } on Object {
      await player.dispose();
      rethrow;
    }
  }

  @override
  Future<void> start() async {
    await _player.stop();
    await _player.resume();
  }

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> dispose() => _player.dispose();
}
