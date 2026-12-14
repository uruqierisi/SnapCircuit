import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The optional background music (Phase 18.8). Independent of sound
/// effects and haptics; the app root starts and pauses it.
abstract interface class MusicPlayer {
  /// Starts or resumes the loop.
  Future<void> play();

  /// Pauses the loop where it is.
  Future<void> pause();
}

/// The live music, created at the composition root (`main.dart`). Null in
/// tests and tools: there is then no music.
final musicPlayerProvider = Provider<MusicPlayer?>((ref) => null);

/// Loops `assets/audio/music/lab_loop.ogg`, an original synthesised piece
/// (`tool/audio/generate_music.py`). It mixes with the player's own audio
/// and never requests audio focus, like the effects (D-057). Loading is
/// lazy: nothing is read until music first plays. Failures are logged and
/// leave the game silent, never blocked.
final class LoopMusic implements MusicPlayer {
  LoopMusic({this.cache});

  /// The asset cache (the game's by default; tests pass their own).
  final AudioCache? cache;
  AudioPlayer? _player;
  Future<AudioPlayer?>? _loading;

  /// The latest request: a pause during the first load wins over the
  /// play that started it.
  bool _wanted = false;

  /// Mixed well under the effects (0.8) so it stays in the background.
  static const double volume = 0.32;

  static const String file = 'music/lab_loop.ogg';

  Future<AudioPlayer?> _ready() => _loading ??= _load();

  Future<AudioPlayer?> _load() async {
    final player = AudioPlayer()
      ..audioCache = cache ?? FlameAudio.audioCache
      ..positionUpdater = null;
    try {
      await player.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
            .build(),
      );
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(volume);
      await player.setSource(AssetSource(file));
      return _player = player;
    } on Exception catch (e) {
      debugPrint('music unavailable: $e');
      await player.dispose();
      return null;
    }
  }

  @override
  Future<void> play() async {
    _wanted = true;
    final player = await _ready();
    if (player == null || !_wanted) return;
    try {
      await player.resume();
    } on Exception catch (e) {
      debugPrint('music could not start: $e');
    }
  }

  @override
  Future<void> pause() async {
    _wanted = false;
    final player = _player;
    if (player == null) return;
    try {
      await player.pause();
    } on Exception catch (e) {
      debugPrint('music could not pause: $e');
    }
  }
}
