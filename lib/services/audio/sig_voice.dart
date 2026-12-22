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

  /// Mix trims (Phase 18F.1 §13.2, §12.3): the victory layers that
  /// overlap (the completing chord, the fanfare, the star chimes and the
  /// moment sting) and the multi-device layers sit lower, so their sum keeps about 3 dB of headroom instead of
  /// peaking near full scale. Every other sound plays at [volume].
  static const Map<String, double> trim = {
    'circuit_complete': 0.7,
    'victory': 0.8,
    'victory_hard': 0.8,
    'victory_super_hard': 0.8,
    'moment_perfect': 0.7,
    'moment_overcharged': 0.7,
    'moment_accent': 0.8,
    'star': 0.85,
    // Several devices in one move: the surge is the one accent; the
    // individual activations stay distinct but under it.
    'power_surge': 0.75,
    'device_on': 0.85,
    'device_chain': 0.85,
    'device_chain_high': 0.85,
  };

  /// The playback volume of `sfx/<file>.wav`.
  static double volumeOf(String file) => volume * (trim[file] ?? 1);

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
      await player.setVolume(volumeOf(file));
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
